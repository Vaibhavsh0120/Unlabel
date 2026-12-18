import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unlabel/app/unlabel_theme.dart';
import 'package:unlabel/core/capture/automatic_label_reader.dart';
import 'package:unlabel/core/capture/barcode_reader.dart';
import 'package:unlabel/core/capture/live_barcode_scanner.dart';
import 'package:unlabel/core/capture/local_label_parser.dart';
import 'package:unlabel/core/capture/live_camera.dart';
import 'package:unlabel/core/network/unlabel_repository.dart';
import 'package:unlabel/features/scanner/presentation/scan_landing_page.dart';
import 'package:unlabel/features/scanner/presentation/scan_processing_overlay.dart';
import 'package:unlabel/features/scanner/presentation/mobile_navigation.dart';

final _photo = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAAC0lEQVR4nGP4DwQACfsD/fteaysAAAAASUVORK5CYII=',
);

class _Camera extends LiveCamera {
  int starts = 0, captures = 0;
  bool active = false, available = true;
  bool torchSupported = false;
  String? controlError;
  @override
  bool get ready => active;
  @override
  bool get busy => false;
  @override
  String? get error =>
      controlError ?? (available ? null : 'Camera permission is needed.');
  @override
  bool get canToggleTorch => torchSupported && controlError == null;
  @override
  Future<void> toggleTorch() async {
    controlError =
        'Flash is unavailable on this camera. Use brighter lighting.';
    notifyListeners();
  }

  @override
  Future<void> start() async {
    starts++;
    active = available;
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    active = false;
    notifyListeners();
  }

  @override
  Future<Uint8List> capture() async {
    captures++;
    return _photo;
  }

  @override
  Future<Uint8List> captureFramed(Size viewport) => capture();

  @override
  Widget buildPreview() =>
      const ColoredBox(key: Key('test-live-feed'), color: Colors.green);
}

class _Reader extends AutomaticLabelReader {
  _Reader() : super(UnlabelRepository(baseUrl: 'https://example.test'));
  final reads = <Map<int, Uint8List>>[];
  Future<AutomaticScanResult> Function()? operation;
  int cancellations = 0;
  @override
  Future<AutomaticScanResult> read(
    Map<int, Uint8List> photos, {
    required Future<bool> Function() allowCloud,
  }) async {
    reads.add(photos);
    return operation != null
        ? operation!()
        : AutomaticScanResult(
            label: readLocalLabel('Synthetic oats', 'Ingredients: Oats'),
          );
  }

  @override
  Future<AutomaticScanResult> lookupBarcode(String code) async {
    reads.add({});
    return operation != null
        ? operation!()
        : AutomaticScanResult(barcode: code);
  }

  @override
  void cancel() {
    cancellations++;
    super.cancel();
  }

  @override
  void dispose() {
    repository.close();
    super.dispose();
  }
}

class _BarcodeScanner extends LiveBarcodeScanner {
  final stream = StreamController<BarcodeDetection>.broadcast();
  bool active = false;
  int starts = 0, stops = 0;
  BarcodeDetection? photoResult;
  final focusPoints = <Offset>[];
  @override
  Future<void> focusAt(Offset position, Size viewport) async {
    focusPoints.add(
      Offset(position.dx / viewport.width, position.dy / viewport.height),
    );
  }

  @override
  Stream<BarcodeDetection> get detections => stream.stream;
  @override
  bool get ready => active;
  @override
  bool get busy => false;
  @override
  String? get error => null;
  @override
  bool get canToggleTorch => false;
  @override
  bool get canSwitchCamera => false;
  @override
  Future<void> start() async {
    starts++;
    active = true;
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    stops++;
    active = false;
    notifyListeners();
  }

  @override
  Widget buildPreview() =>
      const ColoredBox(key: Key('sdk-barcode-feed'), color: Colors.blue);
  @override
  Future<BarcodeDetection?> analyzeBytes(Uint8List bytes) async => photoResult;
  @override
  void dispose() {
    unawaited(stream.close());
    super.dispose();
  }
}

Future<void> _show(
  WidgetTester tester,
  _Camera camera,
  _Reader reader, {
  Future<Uint8List?> Function()? pickPhoto,
  Future<void> Function(AutomaticScanResult, Uint8List?)? onResult,
  LiveBarcodeScanner? barcodeScanner,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: UnlabelTheme.forBrightness(Brightness.light),
      home: ScanLandingPage(
        camera: camera,
        reader: reader,
        barcodeScanner: barcodeScanner,
        pickPhoto: pickPhoto ?? () async => null,
        onResult: onResult ?? (_, _) async {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _finishRead(WidgetTester tester) async {
  // Native decoding needs real event-loop time. The processing indicator
  // keeps scheduling frames until the decoder returns on slower runners.
  for (var attempt = 0; attempt < 100; attempt++) {
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
    if (find.byType(ScanProcessingOverlay).evaluate().isEmpty) break;
  }
  expect(find.byType(ScanProcessingOverlay), findsNothing);
  await tester.pumpAndSettle();
}

const _code = BarcodeDetection('8901764051258', [
  Offset(.15, .25),
  Offset(.45, .25),
  Offset(.45, .45),
  Offset(.15, .45),
]);

Future<void> _track(
  WidgetTester tester,
  _BarcodeScanner scanner,
  BarcodeDetection code,
  int ticks,
) async {
  scanner.stream.add(code);
  await tester.idle();
  await tester.pump();
  for (var count = 0; count < ticks; count++) {
    await tester.pump(const Duration(milliseconds: 200));
    scanner.stream.add(code);
    await tester.pump();
  }
}

void main() {
  testWidgets(
    'barcode tracks the visible label, fills for 2.5 seconds and resets on return',
    (tester) async {
      final camera = _Camera();
      final reader = _Reader();
      final scanner = _BarcodeScanner();
      final report = Completer<void>();
      final opened = <String?>[];
      await _show(
        tester,
        camera,
        reader,
        barcodeScanner: scanner,
        onResult: (value, _) async {
          opened.add(value.barcode);
          await report.future;
        },
      );
      expect(scanner.ready, isTrue);
      expect(camera.ready, isFalse);
      expect(find.textContaining('Keep the barcode'), findsNothing);
      await _track(tester, scanner, _code, 6);
      final preview = tester.getRect(find.byKey(const Key('scan-preview')));
      final focus = tester.getRect(find.byKey(const Key('barcode-focus')));
      expect(focus.center.dx, closeTo(preview.left + preview.width * .3, 2));
      expect(focus.center.dy, closeTo(preview.top + preview.height * .35, 2));
      expect(scanner.focusPoints.single.dx, closeTo(.3, .01));
      expect(scanner.focusPoints.single.dy, closeTo(.35, .01));
      expect(find.text('Search'), findsOneWidget);
      expect(find.textContaining(_code.code), findsNothing);
      expect(find.textContaining('hold still'), findsNothing);
      final search = tester.getSemantics(find.byKey(const Key('scan-primary')));
      expect(search.hint, contains(_code.code.split('').join(' ')));
      expect(search.hint, contains('2.5 seconds'));
      final progress = find.byKey(const Key('barcode-hold-progress'));
      expect(
        tester.widget<FractionallySizedBox>(progress).widthFactor,
        closeTo(.48, .04),
      );
      await _track(tester, scanner, _code, 6);
      await tester.pump(const Duration(milliseconds: 99));
      expect(reader.reads, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(opened, [_code.code]);
      expect(scanner.ready, isFalse);
      scanner.stream.add(_code);
      await tester.pump();
      expect(reader.reads, hasLength(1));
      report.complete();
      await tester.pumpAndSettle();
      expect(scanner.ready, isTrue);
      expect(find.text('View results'), findsNothing);
      expect(find.byKey(const Key('barcode-focus')), findsNothing);
      expect(progress, findsNothing);
      await tester.pumpWidget(const SizedBox());
      camera.dispose();
    },
  );

  testWidgets(
    'changing or losing the code cancels progress and Search opens only the current code',
    (tester) async {
      final camera = _Camera();
      final reader = _Reader();
      final scanner = _BarcodeScanner();
      final opened = <String?>[];
      await _show(
        tester,
        camera,
        reader,
        barcodeScanner: scanner,
        onResult: (value, _) async {
          opened.add(value.barcode);
        },
      );
      await _track(tester, scanner, _code, 10);
      await tester.pump(const Duration(milliseconds: 850));
      expect(opened, isEmpty);
      expect(find.text('Search'), findsNothing);
      expect(find.byKey(const Key('barcode-focus')), findsNothing);
      await _track(tester, scanner, _code, 10);
      const different = BarcodeDetection('8901719135477', []);
      await _track(tester, scanner, different, 3);
      expect(opened, isEmpty);
      expect(find.byKey(const Key('barcode-focus')), findsNothing);
      await tester.tap(find.byKey(const Key('scan-primary')));
      await tester.pumpAndSettle();
      expect(opened, [different.code]);
      expect(scanner.ready, isTrue);
      await tester.pump(const Duration(seconds: 3));
      expect(reader.reads, hasLength(1));
      await tester.pumpWidget(const SizedBox());
      camera.dispose();
    },
  );

  testWidgets('hiding the scanner or rotating clears a partly filled search', (
    tester,
  ) async {
    final camera = _Camera();
    final reader = _Reader();
    final scanner = _BarcodeScanner();
    final visible = ValueNotifier(true);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(768, 1024);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<bool>(
          valueListenable: visible,
          builder: (context, enabled, child) =>
              TickerMode(enabled: enabled, child: child!),
          child: ScanLandingPage(
            camera: camera,
            reader: reader,
            barcodeScanner: scanner,
            pickPhoto: () async => null,
            onResult: (_, _) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _track(tester, scanner, _code, 11);
    visible.value = false;
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    expect(reader.reads, isEmpty);
    expect(scanner.ready, isFalse);
    visible.value = true;
    await tester.pumpAndSettle();
    expect(scanner.ready, isTrue);
    await _track(tester, scanner, _code, 11);
    tester.view.physicalSize = const Size(1024, 768);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    expect(reader.reads, isEmpty);
    expect(find.byKey(const Key('barcode-focus')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    visible.dispose();
    camera.dispose();
  });

  testWidgets('barcode photo waits for Search and clears the still on return', (
    tester,
  ) async {
    final camera = _Camera();
    final reader = _Reader();
    final scanner = _BarcodeScanner()..photoResult = _code;
    await _show(
      tester,
      camera,
      reader,
      barcodeScanner: scanner,
      pickPhoto: () async => _photo,
    );
    await tester.tap(find.byKey(const Key('scan-gallery')));
    await _finishRead(tester);
    await tester.pump(const Duration(seconds: 3));
    expect(reader.reads, isEmpty);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Retake'), findsOneWidget);
    await tester.tap(find.byKey(const Key('scan-primary')));
    await tester.pumpAndSettle();
    expect(reader.reads, hasLength(1));
    expect(find.text('Retake'), findsNothing);
    expect(scanner.ready, isTrue);
    await tester.pumpWidget(const SizedBox());
    camera.dispose();
  });

  testWidgets(
    'SDK stops for Front and background; stale detections never route',
    (tester) async {
      final camera = _Camera();
      final reader = _Reader();
      final scanner = _BarcodeScanner();
      var opened = 0;
      await _show(
        tester,
        camera,
        reader,
        barcodeScanner: scanner,
        onResult: (_, _) async {
          opened++;
        },
      );
      await _track(tester, scanner, _code, 5);
      await tester.tap(find.byKey(const Key('scan-mode-0')));
      await tester.pumpAndSettle();
      expect(scanner.ready, isFalse);
      expect(camera.ready, isTrue);
      scanner.stream.add(const BarcodeDetection('8901764051258', []));
      await tester.pumpAndSettle();
      expect(opened, 0);
      await tester.tap(find.byKey(const Key('scan-mode-2')));
      await tester.pumpAndSettle();
      expect(scanner.ready, isTrue);
      expect(camera.ready, isFalse);
      await _track(tester, scanner, _code, 5);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();
      expect(scanner.ready, isFalse);
      scanner.stream.add(const BarcodeDetection('8901764051258', []));
      await tester.pumpAndSettle();
      expect(opened, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(scanner.ready, isTrue);
      await tester.pumpWidget(const SizedBox());
      camera.dispose();
    },
  );

  testWidgets(
    'reference scanner has subtitle, wide preview and full width capture',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final camera = _Camera();
      await tester.pumpWidget(
        MaterialApp(
          theme: UnlabelTheme.forBrightness(Brightness.light),
          home: Scaffold(
            extendBody: true,
            appBar: AppBar(toolbarHeight: 64, title: const Text('Unlabel')),
            body: ScanLandingPage(
              camera: camera,
              reader: _Reader(),
              pickPhoto: () async => null,
              onResult: (_, _) async {},
            ),
            bottomNavigationBar: MobileNavigation(
              selectedIndex: 1,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Scan Label'), findsOneWidget);
      expect(find.byTooltip('Back to Home'), findsNothing);
      expect(find.byTooltip('Photo reading settings'), findsNothing);
      expect(
        find.text('Point your camera at a product barcode.'),
        findsNothing,
      );
      expect(
        tester.getSize(find.byKey(const Key('scan-preview'))).height,
        greaterThan(340),
      );
      expect(find.text('Capture the front, back or barcode'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('scan-preview'))).width,
        greaterThan(340),
      );
      expect(
        tester.getSize(find.byKey(const Key('scan-primary'))).width,
        greaterThan(330),
      );
      await tester.pumpWidget(const SizedBox());
      camera.dispose();
    },
  );

  testWidgets('mobile shutter exposes one named accessible capture action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    final camera = _Camera();
    await _show(tester, camera, _Reader());
    final data = tester
        .getSemantics(find.byKey(const Key('scan-primary')))
        .getSemanticsData();
    expect(data.label, 'Click Photo');
    expect(data.hasAction(ui.SemanticsAction.tap), isTrue);
    final garden = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              'assets/artwork/scanner-garden-v1.png',
    );
    expect(garden, findsNothing);
    await tester.tap(find.byKey(const Key('scan-primary')));
    await _finishRead(tester);
    expect(camera.captures, 1);
    await tester.pumpWidget(const SizedBox());
    camera.dispose();
    semantics.dispose();
  });

  testWidgets('unavailable camera has one working gallery action', (
    tester,
  ) async {
    final camera = _Camera()..available = false;
    var selections = 0;
    await _show(
      tester,
      camera,
      _Reader(),
      pickPhoto: () async {
        selections++;
        return null;
      },
    );
    expect(find.text('Choose Photo'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('scan-primary')))
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const Key('scan-gallery')));
    await tester.pumpAndSettle();
    expect(selections, 1);
    await tester.pumpWidget(const SizedBox());
    camera.dispose();
  });
  testWidgets(
    'failed flash shows a persistent error while capture stays usable',
    (tester) async {
      final camera = _Camera()..torchSupported = true;
      await _show(tester, camera, _Reader());
      await tester.tap(find.byTooltip('Turn flash on'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Flash is unavailable'), findsOneWidget);
      expect(camera.ready, isTrue);
      expect(
        find.widgetWithIcon(IconButton, Icons.flash_off_rounded),
        findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
      camera.dispose();
    },
  );
  testWidgets(
    'processing retains status without motion when reduced motion is enabled',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: const SizedBox(
              width: 320,
              height: 480,
              child: ScanProcessingOverlay(barcode: true, active: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Reading barcode…'), findsOneWidget);
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('camera starts immediately; background and disposal stop it', (
    tester,
  ) async {
    final camera = _Camera();
    await _show(tester, camera, _Reader());
    expect(camera.starts, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    expect(camera.ready, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(camera.starts, 2);
    await tester.pumpWidget(const SizedBox());
    expect(camera.ready, isFalse);
    camera.dispose();
  });
  testWidgets('capture reads automatically and opens results without a form', (
    tester,
  ) async {
    final camera = _Camera(), reader = _Reader();
    AutomaticScanResult? opened;
    Uint8List? front;
    await _show(
      tester,
      camera,
      reader,
      onResult: (value, photo) async {
        opened = value;
        front = photo;
      },
    );
    await tester.tap(find.byKey(const Key('scan-mode-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('scan-primary')));
    await _finishRead(tester);
    expect(camera.captures, 1);
    expect(camera.ready, isFalse);
    expect(reader.reads.single.keys, [0]);
    expect(find.text('View results'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.byKey(const Key('scan-primary')));
    await tester.pumpAndSettle();
    expect(opened?.label?.ingredients, 'Oats');
    expect(front, _photo);
    expect(find.text('Retake'), findsNothing);
    expect(find.text('View results'), findsNothing);
    expect(camera.ready, isTrue);
    await tester.pumpWidget(const SizedBox());
    camera.dispose();
  });
  testWidgets('gallery cancellation resumes camera; a chosen photo is read', (
    tester,
  ) async {
    final camera = _Camera(), reader = _Reader();
    var photos = 0;
    await _show(
      tester,
      camera,
      reader,
      pickPhoto: () async => photos++ == 0 ? null : _photo,
    );
    await tester.tap(find.byKey(const Key('scan-gallery')));
    await tester.pumpAndSettle();
    expect(camera.ready, isTrue);
    await tester.tap(find.byKey(const Key('scan-gallery')));
    await _finishRead(tester);
    expect(reader.reads, hasLength(1));
    expect(find.text('View results'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    camera.dispose();
  });
  testWidgets(
    'default barcode opens one product page even when catalogue misses',
    (tester) async {
      final camera = _Camera(),
          reader = _Reader()
            ..operation = () async =>
                const AutomaticScanResult(barcode: '8901764051258');
      AutomaticScanResult? opened;
      await _show(
        tester,
        camera,
        reader,
        onResult: (result, _) async => opened = result,
      );
      await tester.tap(find.byKey(const Key('scan-primary')));
      await _finishRead(tester);
      expect(reader.reads.single.keys, [2]);
      expect(opened, isNull);
      await tester.tap(find.byKey(const Key('scan-primary')));
      await tester.pumpAndSettle();
      expect(opened?.barcode, '8901764051258');
      expect(opened?.report, isNull);
      expect(find.byType(TextField), findsNothing);
      await tester.pumpWidget(const SizedBox());
      camera.dispose();
    },
  );
  testWidgets('stop discards a late extraction and permits a new photo', (
    tester,
  ) async {
    final camera = _Camera(), reader = _Reader();
    final pending = Completer<AutomaticScanResult>();
    reader.operation = () => pending.future;
    await _show(tester, camera, reader);
    await tester.tap(find.byKey(const Key('scan-primary')));
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump();
    await tester.tap(find.text('Stop reading'));
    await tester.pumpAndSettle();
    pending.complete(
      AutomaticScanResult(label: readLocalLabel('Late oats', '')),
    );
    await tester.pumpAndSettle();
    expect(find.text('View results'), findsNothing);
    expect(reader.cancellations, greaterThan(0));
    await tester.tap(find.text('Retake'));
    await tester.pumpAndSettle();
    expect(camera.ready, isTrue);
    await tester.pumpWidget(const SizedBox());
    camera.dispose();
  });
  testWidgets(
    'Android lost-picker recovery cannot delay camera or replace a new capture',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      const picker = MethodChannel('plugins.flutter.io/image_picker');
      final pending = Completer<Object?>();
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        picker,
        (call) async => call.method == 'retrieve' ? pending.future : null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          picker,
          null,
        ),
      );
      final camera = _Camera();
      await tester.pumpWidget(
        MaterialApp(
          home: ScanLandingPage(
            camera: camera,
            reader: _Reader(),
            onResult: (_, _) async {},
          ),
        ),
      );
      await tester.pump();
      expect(camera.ready, isTrue);
      await tester.tap(find.byKey(const Key('scan-primary')));
      await _finishRead(tester);
      pending.complete({
        'pathList': ['/late/photo.png'],
        'type': 'image',
      });
      await tester.pumpAndSettle();
      expect(find.text('View results'), findsOneWidget);
      expect(find.textContaining('could not be restored'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      camera.dispose();
      debugDefaultTargetPlatformOverride = null;
    },
  );
  testWidgets(
    'tablet scanner stacks in portrait and fits next to the landscape sidebar',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final size in const [
        Size(744, 1133),
        Size(768, 1024),
        Size(820, 1180),
        Size(1024, 1366),
      ]) {
        for (final scale in [1.0, 1.5, 2.0]) {
          tester.view.physicalSize = size;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          final camera = _Camera();
          final reader = _Reader();
          await tester.pumpWidget(
            MaterialApp(
              theme: UnlabelTheme.forBrightness(Brightness.light),
              home: Builder(
                builder: (context) {
                  final window = MediaQuery.sizeOf(context);
                  final split = window.width > window.height && scale <= 1.5;
                  return Row(
                    children: [
                      SizedBox(
                        width: split ? (window.width >= 1200 ? 240 : 208) : 0,
                      ),
                      Expanded(
                        child: Scaffold(
                          extendBody: true,
                          appBar: AppBar(
                            toolbarHeight: split
                                ? 80
                                : scale > 1.5
                                ? 112
                                : 64,
                          ),
                          bottomNavigationBar: split
                              ? null
                              : MobileNavigation(
                                  selectedIndex: 1,
                                  onDestinationSelected: (_) {},
                                ),
                          body: ScanLandingPage(
                            camera: camera,
                            reader: reader,
                            pickPhoto: () async => null,
                            onResult: (_, _) async {},
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          );
          for (final window in [size, size.flipped, size]) {
            tester.view.physicalSize = window;
            await tester.pumpAndSettle();
            final split = window.width > window.height && scale <= 1.5;
            final preview = tester.getRect(
              find.byKey(const Key('scan-preview')),
            );
            final mode = tester.getRect(find.byKey(const Key('scan-mode-0')));
            final capture = find.byKey(const Key('scan-primary'));
            final gallery = find.byKey(const Key('scan-gallery'));
            if (split) {
              expect(preview.right, lessThan(mode.left));
              expect(preview.width, greaterThan(350));
              expect(tester.getSize(capture).width, greaterThan(300));
            } else {
              expect(preview.bottom, lessThan(mode.top));
              expect(preview.width, lessThanOrEqualTo(720));
              expect(preview.width, closeTo(tester.getSize(capture).width, 1));
            }
            if (scale > 1.5) await tester.ensureVisible(gallery);
            await tester.pumpAndSettle();
            expect(capture.hitTestable(), findsOneWidget);
            expect(gallery.hitTestable(), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
          expect(camera.starts, 1);
          await tester.pumpWidget(const SizedBox());
          camera.dispose();
        }
      }
    },
  );

  testWidgets('Scan fits narrow, short, landscape and enlarged text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final sample in [
      (const Size(320, 568), 1.0),
      (const Size(390, 844), 1.0),
      (const Size(844, 390), 1.0),
      (const Size(320, 844), 2.0),
    ]) {
      tester.view.physicalSize = sample.$1;
      tester.platformDispatcher.textScaleFactorTestValue = sample.$2;
      final camera = _Camera()..available = false;
      await _show(tester, camera, _Reader());
      if (sample.$2 == 1 && sample.$1.width < 650) {
        expect(find.byType(Scrollable), findsNothing);
      }
      expect(
        tester.getSize(find.byKey(const Key('scan-preview'))).height,
        greaterThan(120),
      );
      await tester.ensureVisible(find.byKey(const Key('scan-gallery')));
      expect(
        tester.getRect(find.byKey(const Key('scan-gallery'))).bottom,
        lessThan(sample.$1.height),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      camera.dispose();
    }
  });
}
