import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unlabel/app/unlabel_theme.dart';
import 'package:unlabel/core/models/product_report.dart';
import 'package:unlabel/core/storage/local_store.dart';
import 'package:unlabel/features/scanner/presentation/product_info_page.dart';
import 'package:unlabel/features/scanner/presentation/app_shell.dart';
import 'package:unlabel/features/scanner/presentation/ui_components.dart';

class _MemoryPreferences implements PreferencesAdapter {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> remove(String key) async => values.remove(key);
}

ProductReport _report({bool historical = false}) => ProductReport.fromJson(
  jsonDecode(
    File(
      '../contracts/examples/label-report-v1.${historical ? 'historical' : 'current'}.synthetic.json',
    ).readAsStringSync(),
  ) as JsonMap,
);

Widget _app(ProductReport report, Brightness brightness) => MaterialApp(
  theme: UnlabelTheme.forBrightness(brightness),
  home: ProductInfoPage.report(
    report: report,
    store: LocalStore(preferences: _MemoryPreferences()),
    onChanged: () {},
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('zoom frame follows the photo without forcing a square', (
    tester,
  ) async {
    for (final shape in [2.25, .45, 1.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: ProductPhotoFrame(
                edge: 144,
                name: 'Wrapper',
                zoomUrl: 'https://example.test/wrapper',
                child: AspectRatio(aspectRatio: shape),
              ),
            ),
          ),
        ),
      );
      final size = tester.getSize(find.byType(ExpandableProductPhoto));
      expect(size.aspectRatio, closeTo(shape, .001));
      expect(size.longestSide, closeTo(144, .001));
    }
  });
  setUpAll(() async {
    for (final family in ['Manrope', 'Inter']) {
      final loader = FontLoader(family)
        ..addFont(rootBundle.load('assets/brand/fonts/$family-Variable.ttf'));
      await loader.load();
    }
  });
  testWidgets('evidence and chart adapt without hiding facts', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final width in [390.0, 1440.0]) {
      tester.view.physicalSize = Size(width, 900);
      final input = jsonDecode(
        File('../contracts/examples/label-report-v1.current.synthetic.json')
            .readAsStringSync(),
      ) as JsonMap;
      final cells = input['nutrition']['tables'][0]['nutrients'] as JsonMap;
      for (final field in ['energy', 'protein', 'fat']) {
        cells[field] = {
          ...cells[field] as JsonMap,
          'value': 12.0,
          'reason': null,
        };
      }
      await tester.pumpWidget(
        _app(ProductReport.fromJson(input), Brightness.dark),
      );
      await tester.pumpAndSettle();
      final nutrition = tester.getRect(find.text('Nutrition facts'));
      final claims = tester.getRect(find.text('Claim evidence'));
      final ingredients = tester.getRect(find.text('Ingredient declaration'));
      expect(nutrition.width, greaterThan(0));
      expect(claims.width, greaterThan(0));
      expect(ingredients.width, greaterThan(0));
      final energy = tester.getRect(find.byKey(const Key('nutrition-energy')));
      final protein = tester.getRect(
        find.byKey(const Key('nutrition-protein')),
      );
      final fat = tester.getRect(find.byKey(const Key('nutrition-fat')));
      expect(fat.top, greaterThanOrEqualTo(energy.bottom));
      if (width == 390) {
        expect(
          tester
              .getSize(find.byKey(const Key('report-evidence-summary')))
              .height,
          lessThanOrEqualTo(240),
          reason: 'The phone overview stays compact at default text size.',
        );
      }
      expect(
        protein.top,
        greaterThanOrEqualTo(fat.bottom),
        reason: 'Nutrients with concentration bands precede unbanded rows.',
      );
      expect(find.text('Total sugars'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets(
    'allergen tab and missing facts disclosure retain their details',
    (tester) async {
      final report = _report();
      await tester.pumpWidget(_app(report, Brightness.light));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Allergens'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Allergens'));
      await tester.pumpAndSettle();
      expect(find.text('Contains'), findsOneWidget);
      expect(find.text('Milk'), findsOneWidget);
      expect(find.text('May contain'), findsOneWidget);
      final unknownItems = {...report.missingInputs, ...report.warnings};
      final showMore = find.text('+${unknownItems.length - 4} more');
      await tester.ensureVisible(showMore);
      await tester.pumpAndSettle();
      await tester.tap(showMore);
      await tester.pumpAndSettle();
      expect(find.text('Show less'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('desktop results navigation invokes each app destination', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final visits = <String>[];
    final nav = ShellNavigation(
      selectedIndex: 0,
      onSelect: (index) => visits.add('tab-$index'),
      onHistory: () => visits.add('history'),
      onInsights: () => visits.add('insights'),
      onSearch: () => visits.add('search'),
      onProfile: () => visits.add('profile'),
      onNotifications: () => visits.add('notifications'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ShellPage(
          title: 'Product info',
          navigation: nav,
          body: const SizedBox(),
          showMobileNavigation: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('desktop-sidebar')), findsOneWidget);
    for (final index in [0, 1, 2, 3]) {
      await tester.tap(find.byKey(Key('desktop-nav-$index')));
    }
    await tester.tap(find.byKey(const Key('desktop-nav-4')));
    await tester.tap(find.byKey(const Key('desktop-nav-5')));
    await tester.tap(find.bySemanticsLabel('Profile'));
    await tester.tap(find.byTooltip('Notifications'));
    expect(visits, [
      'tab-0',
      'tab-1',
      'tab-2',
      'tab-3',
      'history',
      'insights',
      'profile',
      'notifications',
    ]);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'reference report sections preserve facts and disclose all evidence',
    (tester) async {
      final report = _report();
      await tester.pumpWidget(_app(report, Brightness.light));
      await tester.pumpAndSettle();
      expect(find.text('Product info'), findsOneWidget);
      expect(find.text(report.name), findsOneWidget);
      expect(find.byKey(const Key('report-product-card')), findsOneWidget);
      expect(find.byKey(const Key('report-evidence-summary')), findsOneWidget);
      expect(find.text('Contradicted'), findsOneWidget);
      expect(find.text(report.claims.single.reason), findsOneWidget);
      expect(find.text('30 g'), findsOneWidget);
      expect(find.text('About 3 sugar cubes'), findsOneWidget);
      expect(
        find.textContaining('12 g total sugars · Per serving (40 g)'),
        findsOneWidget,
      );
      expect(find.textContaining('/100'), findsNothing);
      expect(find.text('0 g'), findsNothing);
      expect(
        find
            .byType(Image)
            .evaluate()
            .every((element) => (element.widget as Image).image is AssetImage),
        isTrue,
      );

      final evidence = find.byKey(const Key('report-nutrient-evidence'));
      await tester.ensureVisible(evidence);
      await tester.pumpAndSettle();
      await tester.tap(find.text('All nutrients, evidence & sources'));
      await tester.pumpAndSettle();
      for (final nutrient in report.nutrients) {
        expect(find.text(nutrient.basisLabel), findsWidgets);
      }
      expect(find.text('Fibre'), findsOneWidget);
      expect(find.text('Added sugars'), findsOneWidget);
      expect(
        find.text('Observed 2026-10-07'),
        findsNWidgets(report.nutrients.length),
      );
      expect(find.text('Source references'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('report cards grow and remain reachable at supported widths', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.devicePixelRatio = 1;
    for (final brightness in Brightness.values) {
      for (final width in [320.0, 390.0, 768.0, 1440.0]) {
        for (final scale in width == 320 ? [1.0, 2.0] : [1.0]) {
          tester.view.physicalSize = Size(width, 844);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          await tester.pumpWidget(
            _app(_report(historical: width == 768), brightness),
          );
          await tester.pumpAndSettle();
          final productRect = tester.getRect(
            find.byKey(const Key('report-product-card')),
          );
          expect(productRect.left, greaterThanOrEqualTo(0));
          expect(productRect.right, lessThanOrEqualTo(width));
          for (final key in [
            'report-evidence-summary',
            'report-nutrition-snapshot',
          ]) {
            final target = find.byKey(Key(key));
            await tester.ensureVisible(target);
            await tester.pumpAndSettle();
            final rect = tester.getRect(target);
            expect(rect.left, greaterThanOrEqualTo(0));
            expect(rect.right, lessThanOrEqualTo(width));
            expect(
              tester.takeException(),
              isNull,
              reason: '$brightness, width $width, text scale $scale',
            );
          }
          for (final section in [
            'Ingredients & allergens',
            'Source references',
          ]) {
            await tester.ensureVisible(find.text(section));
            await tester.pumpAndSettle();
            expect(find.text(section).hitTestable(), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        }
      }
    }
  });
}
