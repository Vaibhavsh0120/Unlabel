import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/layout/window_layout.dart';
import '../core/accounts/account_auth.dart';
import '../core/accounts/account_controller.dart';
import '../core/accounts/account_sync_api.dart';
import '../core/accounts/google_account_provider.dart';
import '../core/accounts/profile_media.dart';
import '../core/accounts/selfhost_account_auth.dart';
import '../core/accounts/selfhost_auth_client.dart';
import '../core/accounts/selfhost_account_session_storage.dart';
import '../core/accounts/web_google_provider.dart';
import '../core/accounts/selfhost_profile_media.dart';
import '../core/interaction/ui_feedback.dart';
import '../core/notifications/notification_controller.dart';
import '../core/models/comparison_product.dart';
import '../core/network/scanner_auth.dart';
import '../core/network/unlabel_repository.dart';
import '../core/storage/local_store.dart';
import '../core/widgets/brand_mark.dart';
import '../core/widgets/notification_bell.dart';
import 'artwork_warmup.dart';
import '../features/account/presentation/profile_page.dart';
import '../features/account/presentation/notifications_page.dart';
import '../features/account/presentation/profile_avatar.dart';
import '../features/account/presentation/auth_page.dart';
import '../features/scanner/presentation/compare_page.dart';
import '../features/scanner/presentation/app_shell.dart';
import '../features/scanner/presentation/home_page.dart';
import '../features/scanner/presentation/desktop_navigation.dart';
import '../features/scanner/presentation/insights_page.dart';
import '../features/scanner/domain/insight_controller.dart';
import '../features/scanner/domain/insight_catalogue.dart';
import '../core/capture/automatic_label_reader.dart';
import '../core/capture/live_barcode_scanner.dart';
import '../features/scanner/presentation/product_info_page.dart';
import '../features/scanner/presentation/library_page.dart';
import '../features/scanner/presentation/mobile_navigation.dart';
import '../features/scanner/presentation/product_search_page.dart';
import '../features/scanner/presentation/scan_landing_page.dart';
import '../features/scanner/presentation/sources_page.dart';
import '../features/scanner/presentation/startup_page.dart';
import '../features/scanner/presentation/ui_components.dart';
import '../features/scanner/presentation/welcome_page.dart';
import 'build_info.dart';
import 'firebase_options.dart';
import 'not_found_page.dart';
import 'unlabel_theme.dart';
import 'web_appearance.dart';
import 'web_route.dart';

class UnlabelApp extends StatefulWidget {
  const UnlabelApp({
    this.repository,
    this.store,
    this.accountController,
    this.barcodeScannerFactory,
    this.initialUri,
    this.showWelcome = true,
    super.key,
  });
  final UnlabelRepository? repository;
  final LocalStore? store;
  final AccountController? accountController;

  /// Dependency boundary for deterministic camera tests and embedded hosts.
  /// Production defaults to the maintained scanner SDK.
  final LiveBarcodeScanner Function()? barcodeScannerFactory;

  /// Composition can provide an entry URI; browser startup defaults to Uri.base.
  final Uri? initialUri;
  final bool showWelcome;
  @override
  State<UnlabelApp> createState() => _UnlabelAppState();
}

class _UnlabelAppState extends State<UnlabelApp> {
  ThemeMode _themeMode = ThemeMode.light;
  int _appearanceRevision = 0;
  bool _loading = true, _welcome = true, _welcomeDismissed = false;
  bool _missingPageRecovered = false;
  late final UnlabelRepository _repository;
  late final LocalStore _store;
  late final AccountController _account;
  late final ProfileMediaController _profileMedia;
  http.Client? _selfhostHttp;
  SelfhostAccountAuth? _selfhostAccountAuth;
  late final NotificationController _notifications;
  bool _pendingNotificationOpen = false, _notificationRouteOpen = false;
  bool _showSignInReturn = false;
  bool _accountRestored = false;
  final _navigator = GlobalKey<NavigatorState>();
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  String? _identity;
  String? _accountData;
  int _libraryRevision = 0;
  @override
  void initState() {
    super.initState();
    _store = widget.store ?? LocalStore();
    if (BuildInfo.selfhostAuth && widget.accountController == null) {
      _selfhostAccountAuth = _createSelfhostAuth();
    }
    _repository =
        widget.repository ??
        UnlabelRepository(
          baseUrl: BuildInfo.backendBaseUrl,
          auth: _scannerAuth(),
        );
    _account =
        widget.accountController ??
        AccountController(
          auth: _accountAuth(),
          api: AccountSyncApi(baseUrl: BuildInfo.backendBaseUrl),
          guestStore: _store,
          preferences: _store.preferences,
        );
    _notifications = NotificationController(
      preferences: _store.preferences,
      repository: _repository,
    );
    unawaited(_notifications.start(_openNotifications));
    _identity = _account.identity?.uid;
    _showSignInReturn = isAccountSignInReturnUri(
      widget.initialUri ?? Uri.base,
      rawUrl: widget.initialUri == null ? currentWebEntryUrl : null,
    );
    if (_showSignInReturn) clearAuthActionUrl();
    _profileMedia = ProfileMediaController(
      auth: _account.auth,
      preferences: _store.preferences,
      repository: widget.accountController == null
          ? _profileRepository()
          : null,
    );
    unawaited(_profileMedia.start());
    _account.addListener(_accountChanged);
    unawaited(_restoreAccount());
    unawaited(_restore());
  }

  SelfhostAccountAuth? _createSelfhostAuth() {
    final origin = Uri.tryParse(BuildInfo.backendBaseUrl);
    if (origin == null) return null;
    final client = http.Client();
    try {
      final auth = SelfhostAuthClient(
        origin: origin,
        client: client,
        allowInsecureLoopback: kDebugMode,
      );
      final nativeGoogle =
          !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS);
      final google = nativeGoogle
          ? NativeGoogleAccountProvider(
              useNonce: true,
              clientId: defaultTargetPlatform == TargetPlatform.iOS
                  ? UnlabelFirebaseOptions.ios.iosClientId
                  : null,
              serverClientId: UnlabelFirebaseOptions.googleServerClientId,
            )
          : null;
      final account = SelfhostAccountAuth(
        client: auth,
        googleIdToken: google?.idToken,
        googleNonce: google == null ? null : () => google.nonce,
        googleLoginRedirect: kIsWeb
            ? () => startGoogleRedirect(BuildInfo.backendBaseUrl)
            : null,
        takeGoogleRedirect: kIsWeb ? takeGoogleRedirect : null,
        googleOAuth: kIsWeb
            ? (token) => googleOAuth(BuildInfo.backendBaseUrl, token: token)
            : null,
        prepareGoogleOAuth: kIsWeb ? prepareGoogleOAuth : null,
        cancelGoogleOAuth: kIsWeb ? cancelGoogleOAuth : null,
        emailRedirect: Uri.parse(
          'https://unlabel-india.vercel.app/account-confirmation.html',
        ),
        recoveryRedirect: Uri.parse(
          'https://unlabel-india.vercel.app/account-recovery.html',
        ),
        sessionStorage: SecureSelfhostAccountSessionStorage(
          const FlutterSecureStorage(
            webOptions: WebOptions(useSessionStorage: true),
          ),
        ),
      );
      _selfhostHttp = client;
      return account;
    } on ArgumentError {
      client.close();
      return null;
    }
  }

  Future<void> _restoreAccount() async {
    try {
      await _account.start();
    } finally {
      if (mounted) setState(() => _accountRestored = true);
    }
  }

  AccountAuth _accountAuth() {
    if (BuildInfo.selfhostAuth) {
      return _selfhostAccountAuth ?? UnavailableAccountAuth();
    }
    try {
      return FirebaseAccountAuth(
        options: UnlabelFirebaseOptions.currentPlatform,
        googleServerClientId: UnlabelFirebaseOptions.googleServerClientId,
      );
    } on UnsupportedError {
      return UnavailableAccountAuth();
    }
  }

  ProfileMediaRepository? _profileRepository() {
    if (BuildInfo.selfhostAuth) {
      final auth = _selfhostAccountAuth;
      final client = _selfhostHttp;
      return auth == null || client == null
          ? null
          : SelfhostProfileMediaRepository(
              origin: Uri.parse(BuildInfo.backendBaseUrl),
              auth: auth,
              client: client,
            );
    }
    try {
      return FirebaseProfileMediaRepository(
        options: UnlabelFirebaseOptions.currentPlatform,
      );
    } on UnsupportedError {
      return null;
    }
  }

  ScannerAuth _scannerAuth() {
    if (BuildInfo.selfhostAuth) {
      final account = widget.accountController?.auth ?? _selfhostAccountAuth;
      return account is SelfhostAccountAuth
          ? account.scannerAuth
          : const UnavailableScannerAuth();
    }
    try {
      return FirebaseScannerAuth(
        options: UnlabelFirebaseOptions.currentPlatform,
      );
    } on UnsupportedError {
      return const UnavailableScannerAuth();
    }
  }

  void _accountChanged() {
    if (!mounted) return;
    final identity = _account.identity?.uid;
    if (identity != _identity) {
      _identity = identity;
      // Old forms/reports retain the previous owner's storage object.
      _navigator.currentState?.popUntil((route) => route.isFirst);
    }
    final data = _account.localData?.encoded;
    if (data != _accountData) {
      _accountData = data;
      _libraryRevision++;
    }
    setState(() {});
  }

  Future<void> _restore() async {
    final revision = _appearanceRevision;
    String appearance = 'light';
    try {
      appearance = await _store.appearance();
    } on AppFailure {
      /* Light default. */
    }
    final welcome = widget.showWelcome && !await _store.welcomeCompleted();
    if (!mounted) return;
    setState(() {
      if (revision == _appearanceRevision) {
        _themeMode = ThemeMode.values.byName(appearance);
        setWebAppearance(appearance);
      }
      _welcome = welcome && !_missingPageRecovered && !_welcomeDismissed;
      _loading = false;
    });
    if (_pendingNotificationOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openNotifications());
    }
  }

  void _openNotifications() {
    if (!mounted || _notificationRouteOpen) return;
    final navigator = _navigator.currentState;
    if (_loading || navigator == null) {
      _pendingNotificationOpen = true;
      return;
    }
    _pendingNotificationOpen = false;
    _notificationRouteOpen = true;
    navigator
        .push<void>(
          MaterialPageRoute(
            builder: (_) => NotificationsPage(controller: _notifications),
          ),
        )
        .whenComplete(() => _notificationRouteOpen = false);
  }

  Future<void> _continue() async {
    // A delayed initial read must not restore Welcome after a root auth exit.
    _welcomeDismissed = true;
    try {
      await _store.completeWelcome();
      unawaited(UiFeedback.confirmed());
    } on AppFailure catch (error) {
      _messenger.currentState?.showSnackBar(
        SnackBar(content: Text(error.userMessage)),
      );
    }
    if (mounted) setState(() => _welcome = false);
  }

  Future<void> _welcomeSignIn() async {
    final context = _navigator.currentContext;
    if (context == null) return;
    await ProfilePage.showSignIn(context, _account, fromProfile: false);
    if (mounted && _account.identity != null) await _continue();
  }

  Future<void> _setAppearance(ThemeMode mode) async {
    _appearanceRevision++;
    try {
      await _store.setAppearance(mode.name);
      if (!mounted) return;
      setState(() => _themeMode = mode);
      setWebAppearance(mode.name);
      unawaited(UiFeedback.selection());
    } on AppFailure catch (error) {
      _messenger.currentState?.showSnackBar(
        SnackBar(content: Text(error.userMessage)),
      );
    }
  }

  @override
  void dispose() {
    _profileMedia.dispose();
    _notifications.dispose();
    _account.removeListener(_accountChanged);
    if (widget.accountController == null) {
      _account.dispose();
      _account.auth.dispose();
      _account.api.close();
    }
    if (widget.repository == null) _repository.close();
    _selfhostHttp?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Unlabel',
    navigatorKey: _navigator,
    scaffoldMessengerKey: _messenger,
    debugShowCheckedModeBanner: false,
    theme: UnlabelTheme.forBrightness(Brightness.light),
    darkTheme: UnlabelTheme.forBrightness(Brightness.dark),
    themeMode: _themeMode,
    initialRoute: _showSignInReturn
        ? '/'
        : isMissingWebPage
        ? '/not-found'
        : null,
    builder: (context, child) => NotificationScope(
      controller: _notifications,
      child: ProfileMediaScope(
        controller: _profileMedia,
        child: ArtworkWarmup(
          target: _artworkTarget,
          child: _RootPageScope(buildPage: _rootPage, child: child!),
        ),
      ),
    ),
    onGenerateInitialRoutes: (name) => [_pageRoute(RouteSettings(name: name))],
    onGenerateRoute: _pageRoute,
  );

  ArtworkTarget get _artworkTarget {
    if (_showSignInReturn) return ArtworkTarget.signIn;
    if (isMissingWebPage && !_missingPageRecovered) {
      return ArtworkTarget.missing;
    }
    if (_loading) return ArtworkTarget.pending;
    return _welcome ? ArtworkTarget.welcome : ArtworkTarget.home;
  }

  Route<void> _pageRoute(RouteSettings settings) {
    // Recovery belongs to the route, not to the account-keyed client state.
    // A fresh unknown route must still show its own missing-page screen.
    var missing = settings.name != '/';
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (context) => _RootPageScope.of(context).buildPage(missing, () {
        missing = false;
        // Entering the app from recovery stays on Home on later rebuilds.
        _missingPageRecovered = true;
        if (_welcome) setState(() => _welcome = false);
      }),
    );
  }

  void _finishSignInReturn() {
    setState(() {
      _showSignInReturn = false;
      _welcome = false;
    });
    unawaited(_continue());
  }

  Widget _rootPage(bool missing, VoidCallback onRecovered) {
    if (_showSignInReturn) {
      // The Firebase return carries no reset outcome and cannot choose a UID.
      // Finish SDK session restoration before deciding which account UI to show.
      if (!_accountRestored) {
        return kIsWeb ? const Scaffold() : const StartupPage();
      }
      if (_account.identity != null) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Profile'),
            leading: IconButton(
              key: const ValueKey('account-return-home'),
              tooltip: 'Back to Unlabel',
              onPressed: _finishSignInReturn,
              icon: const Icon(Icons.arrow_back),
            ),
          ),
          body: ProfilePage(
            controller: _account,
            onNotifications: _openNotifications,
            onContinue: _finishSignInReturn,
            embedded: true,
            showHeader: false,
            themeMode: _themeMode,
            onThemeModeChanged: (mode) => unawaited(_setAppearance(mode)),
          ),
        );
      }
      return AuthPage(
        controller: _account,
        fromProfile: false,
        onComplete: _finishSignInReturn,
      );
    }
    return _loading && !missing && !_missingPageRecovered
        ? kIsWeb
              ? const Scaffold()
              : const StartupPage()
        : _welcome && !missing
        ? WelcomePage(
            onContinue: () => unawaited(_continue()),
            onSignIn: () => unawaited(_welcomeSignIn()),
          )
        : _ClientHome(
            key: ValueKey(_identity ?? 'guest'),
            repository: _repository,
            barcodeScannerFactory: widget.barcodeScannerFactory,
            store: _account.activeStore,
            account: _account,
            libraryRevision: _libraryRevision,
            themeMode: _themeMode,
            onThemeModeChanged: (mode) => unawaited(_setAppearance(mode)),
            showNotFound: missing,
            onNotifications: _openNotifications,
            onMissingPageRecovered: onRecovered,
          );
  }
}

/// Keeps routed shells current when appearance, restored state or identity changes.
class _RootPageScope extends InheritedWidget {
  const _RootPageScope({required this.buildPage, required super.child});
  final Widget Function(bool missing, VoidCallback onRecovered) buildPage;
  static _RootPageScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RootPageScope>()!;
  @override
  bool updateShouldNotify(_RootPageScope oldWidget) => true;
}

class _ClientHome extends StatefulWidget {
  const _ClientHome({
    required this.repository,
    required this.store,
    required this.account,
    required this.libraryRevision,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onMissingPageRecovered,
    required this.onNotifications,
    this.showNotFound = false,
    this.barcodeScannerFactory,
    super.key,
  });
  final UnlabelRepository repository;
  final LocalStore store;
  final AccountController account;
  final int libraryRevision;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback onMissingPageRecovered;
  final VoidCallback onNotifications;
  final bool showNotFound;
  final LiveBarcodeScanner Function()? barcodeScannerFactory;
  @override
  State<_ClientHome> createState() => _ClientHomeState();
}

class _ClientHomeState extends State<_ClientHome> with WidgetsBindingObserver {
  late int _tab = widget.showNotFound ? -1 : 0;
  int _sourcesPreviousTab = 0;
  int _refreshKey = 0;
  bool _searching = false;
  final _searchFocus = FocusNode();
  late final _insightController = InsightController(
    preferences: widget.store.preferences,
  );
  // This state is keyed by verified account UID/guest. Confirmation envelopes
  // never leave memory, and disposal on sign-out/account changes drops them.
  final _comparisonReports = <ProductReport>[];
  ComparisonProduct? _compareStart;

  void _fromResults(VoidCallback action) {
    if (!mounted) return;
    final shellRoute = ModalRoute.of(context);
    Navigator.of(context)
        .popUntil((route) => route == shellRoute || route.isFirst);
    action();
  }

  ShellNavigation get _shellNavigation => ShellNavigation(
    selectedIndex: _tab,
    onSelect: (index) => _fromResults(() {
      _closeSearch();
      _selectTab(index);
    }),
    onCompare: (product) => _fromResults(() {
      _selectTab(2);
      setState(() => _compareStart = product);
    }),
    onHistory: () => _fromResults(() => _library(2)),
    onInsights: () => _fromResults(_insights),
    onSources: () => _fromResults(_sources),
    onSearch: () => _fromResults(_search),
    onProfile: () => _fromResults(_profile),
    onNotifications: _notifications,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_insightController.start());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _insightController.refreshDay();
      unawaited(NotificationScope.maybeOf(context)?.refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _insightController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _closeSearch() {
    _searchFocus.unfocus();
    setState(() => _searching = false);
  }

  void _search() {
    _leaveMissingPage();
    setState(() => _searching = true);
    // The input is already attached, so focus stays in the initiating tap.
    // Mobile browsers may reject a soft keyboard opened after route animation.
    _searchFocus.requestFocus();
  }

  void _selectTab(int value) {
    if (_searching) _closeSearch();
    if (_tab == value) return;
    _leaveMissingPage();
    unawaited(UiFeedback.selection());
    setState(() {
      if (value != 2) _compareStart = null;
      _tab = value;
    });
  }

  void _leaveMissingPage() {
    if (_tab == -1) {
      clearMissingWebPage();
      widget.onMissingPageRecovered();
      setState(() => _tab = 0);
    }
  }

  @override
  void didUpdateWidget(covariant _ClientHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.libraryRevision != widget.libraryRevision) _refreshKey++;
  }

  void _changed() {
    if (mounted) setState(() => _refreshKey++);
  }

  Future<void> _record(ProductReport report) async {
    if (report.confirmedComparisonObservation != null) {
      _comparisonReports.removeWhere((entry) => entry.id == report.id);
      _comparisonReports.insert(0, report);
      if (_comparisonReports.length > 40) _comparisonReports.removeLast();
    }
    try {
      await widget.store.record(report);
      _changed();
    } on AppFailure catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.userMessage)));
      }
    }
  }

  Future<void> _openReport(
    ProductReport report, {
    bool record = false,
    List<String> frontClaims = const [],
  }) async {
    if (!mounted) return;
    if (record) unawaited(_record(report));
    await Navigator.of(context).push<void>(
      ShellContentRoute<void>(
        context: context,
        builder: (_) => ProductInfoPage.report(
          frontClaims: frontClaims,
          repository: widget.repository,
          navigation: _shellNavigation,
          report: report,
          store: widget.store,
          onChanged: _changed,
        ),
      ),
    );
  }

  Future<void> _lookup(bool barcode) async {
    if (barcode) {
      _selectTab(1);
    } else {
      _search();
    }
  }

  Future<void> _scanResult(AutomaticScanResult result, Uint8List? front) async {
    if (!mounted) return;
    if (result.report != null) return _openReport(result.report!, record: true);
    // A known barcode can open its single compatible source directly. Text-only
    // matches stay optional choices, and never replace the machine-read label.
    if (result.label == null && result.candidates.length == 1) {
      final product = await widget.repository.loadResearchProduct(
        result.candidates.single.entryId,
      );
      if (!mounted) return;
      return Navigator.of(context).push<void>(
        ShellContentRoute<void>(
          context: context,
          builder: (_) => ProductInfoPage.research(
            repository: widget.repository,
            product: product,
            navigation: _shellNavigation,
          ),
        ),
      );
    }
    if (result.label != null) {
      return Navigator.of(context).push<void>(
        ShellContentRoute<void>(
          context: context,
          builder: (_) => ProductInfoPage.extracted(
            navigation: _shellNavigation,
            label: result.label!,
            photo: front,
            localFallback: result.localFallback,
            repository: widget.repository,
            barcode: result.barcode,
            candidates: result.candidates,
            catalogueCandidates: result.catalogueCandidates,
            onOpenReport: (report) => _openReport(
              report,
              record: true,
              frontClaims: result.label!.frontClaims,
            ),
          ),
        ),
      );
    }
    if (result.candidates.isEmpty && result.barcode != null) {
      return Navigator.of(context).push<void>(
        ShellContentRoute<void>(
          context: context,
          builder: (_) => ProductInfoPage.barcode(
            barcode: result.barcode!,
            repository: widget.repository,
            navigation: _shellNavigation,
          ),
        ),
      );
    }
    final candidate = await showModalBottomSheet<ResearchedCandidate>(
      context: context,
      useSafeArea: true,
      builder: (context) => ListView(
        shrinkWrap: true,
        children: [
          const ListTile(title: Text('Choose your package')),
          for (final candidate in result.candidates)
            ListTile(
              title: Text(candidate.name),
              subtitle: Text(
                [
                  candidate.brand,
                  candidate.variant,
                  candidate.quantity,
                ].whereType<String>().join(' · '),
              ),
              onTap: () => Navigator.pop(context, candidate),
            ),
        ],
      ),
    );
    if (candidate != null && mounted) {
      final product = await widget.repository.loadResearchProduct(
        candidate.entryId,
      );
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        ShellContentRoute<void>(
          context: context,
          builder: (_) => ProductInfoPage.research(
            repository: widget.repository,
            product: product,
            navigation: _shellNavigation,
          ),
        ),
      );
    }
  }

  void _library(int oldTab) {
    _leaveMissingPage();
    if (_searching) _closeSearch();
    if (oldTab == 1) {
      _selectTab(3);
      return;
    }
    // History is a peer destination on desktop, just like Home and Saved.
    // Replacing only the body keeps the existing header/sidebar stationary.
    if (_desktopLayout) {
      _selectTab(4);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ShellPage(
          title: 'History',
          selectedIndex: 4,
          navigation: _shellNavigation,
          body: LibraryPage(
            saved: false,
            showTitle: false,
            store: widget.store,
            refreshKey: _refreshKey,
            onOpenReport: _openReport,
            onLookup: () => _fromResults(() => _lookup(true)),
            onChanged: _changed,
          ),
        ),
      ),
    );
  }

  void _appearance() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            for (final mode in ThemeMode.values)
              ListTile(
                title: Text(switch (mode) {
                  ThemeMode.light => 'Light',
                  ThemeMode.dark => 'Dark',
                  ThemeMode.system => 'System',
                }),
                trailing: widget.themeMode == mode
                    ? const Icon(Icons.check)
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  widget.onThemeModeChanged(mode);
                },
              ),
          ],
        ),
      ),
    ),
  );
  void _about() => showAboutDialog(
    context: context,
    applicationName: 'Unlabel',
    applicationVersion: '${BuildInfo.version} (${BuildInfo.buildNumber})',
    applicationIcon: const AppSymbol(size: 64),
    children: const [
      Text('Know Beyond the Label'),
      SizedBox(height: 16),
      Text(
        'Guest history and saved products stay on this device. Signing in enables private account sync. Confirmed structured public package facts are stored separately.',
      ),
      SizedBox(height: 12),
      Text(
        'Solar icons by 480 Design — CC BY 4.0. Bundled typefaces: Manrope, Inter and Cormorant Garamond — SIL Open Font License.',
      ),
    ],
  );
  void _profile() {
    _leaveMissingPage();
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(
            toolbarHeight: 72,
            title: const Text(
              'Profile',
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            ),
          ),
          body: ProfilePage(
            controller: widget.account,
            embedded: true,
            showHeader: false,
            themeMode: widget.themeMode,
            onThemeModeChanged: widget.onThemeModeChanged,
            onSaved: () {
              Navigator.of(context).pop();
              _selectTab(3);
            },
            onScans: () {
              Navigator.of(context).pop();
              _library(2);
            },
            onContinue: () => Navigator.of(context).pop(),
            onAppearance: _appearance,
            onAbout: _about,
            onNotifications: _notifications,
          ),
        ),
      ),
    );
  }

  void _insights() {
    _insightController.setTopic(InsightTopic.all);
    _selectTab(5);
  }

  void _sources() {
    if (_tab != 6) _sourcesPreviousTab = _tab < 0 ? 0 : _tab;
    if (_searching) _closeSearch();
    _selectTab(6);
  }

  void _sourceBack() => _selectTab(_sourcesPreviousTab);

  bool get _desktopLayout => WindowLayout.desktop(context);

  void _notifications() => widget.onNotifications();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 21;
    final desktop = _desktopLayout;
    return PopScope(
      canPop: !_searching && _tab < 4,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _searching) {
          _closeSearch();
        } else if (!didPop && _tab >= 4) {
          if (_tab == 6) {
            _sourceBack();
          } else {
            _selectTab(0);
          }
        }
      },
      child: AppShellScope(
        navigation: _shellNavigation,
        child: Row(
          children: [
            if (desktop)
              DesktopNavigation(
                selectedIndex: _tab,
                onSelect: _selectTab,
                onHistory: () => _library(2),
                onInsights: _insights,
              ),
            Expanded(
              key: const ValueKey("client-workspace"),
              child: Scaffold(
                extendBody: true,
                appBar: _searching
                    ? null
                    : desktop
                    ? DesktopTopBar(
                        onSearch: _search,
                        onProfile: _profile,
                        onNotifications: _notifications,
                      )
                    : AppBar(
                        leading: _tab >= 4
                            ? BackButton(
                                onPressed: _tab == 6
                                    ? _sourceBack
                                    : () => _selectTab(0),
                              )
                            : null,
                        toolbarHeight: largeText
                            ? (MediaQuery.sizeOf(context).height < 500
                                  ? 88
                                  : 112)
                            : 64,
                        title: _tab == 6
                            ? const Text('Our Sources')
                            : _tab == 5
                            ? const Text('Insights')
                            : _tab == 4
                            ? const Text('History')
                            : BrandHomeButton(
                                key: const Key('mobile-brand-home'),
                                onPressed: () => _selectTab(0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Unlabel',
                                            style: theme
                                                .textTheme
                                                .headlineMedium
                                                ?.copyWith(fontSize: 30),
                                          ),
                                          if (!largeText) ...[
                                            const SizedBox(width: 6),
                                            const BrandLeaf(size: 30),
                                          ],
                                        ],
                                      ),
                                    ),
                                    if (MediaQuery.sizeOf(context).width >=
                                            360 &&
                                        (!largeText ||
                                            MediaQuery.sizeOf(context).height >=
                                                500))
                                      Text(
                                        'Know Beyond the Label',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                  ],
                                ),
                              ),
                        actions: [
                          NotificationBell(onPressed: _notifications),
                          IconButton(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            onPressed: () => _lookup(false),
                            tooltip: 'Search products',
                            icon: const FeatureIcon('magnifer'),
                          ),
                          IconButton(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            onPressed: _profile,
                            tooltip: 'Profile',
                            icon: const ExcludeSemantics(
                              child: AccountAvatar(size: 40),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                body: Stack(
                  children: [
                    Offstage(
                      offstage: _searching,
                      child: TickerMode(
                        enabled: !_searching,
                        child: switch (_tab) {
                          -1 => NotFoundPage(onHome: () => _selectTab(0)),
                          0 => HomePage(
                            store: widget.store,
                            refreshKey: _refreshKey,
                            onLookup: _lookup,
                            onEnterLabel: () => _selectTab(1),
                            onCompare: () => _selectTab(2),
                            onOpenReport: _openReport,
                            onLibrary: _library,
                            desktop: desktop,
                            insightController: _insightController,
                            onInsights: _insights,
                            onSources: _sources,
                          ),
                          1 => ScanLandingPage(
                            reader: AutomaticLabelReader(widget.repository),
                            barcodeScannerFactory: widget.barcodeScannerFactory,
                            onResult: _scanResult,
                          ),
                          2 => ComparePage(
                            barcodeScannerFactory: widget.barcodeScannerFactory,
                            initialProduct: _compareStart,
                            onOpenListing: (product) =>
                                Navigator.of(context).push<void>(
                                  ShellContentRoute<void>(
                                    context: context,
                                    builder: (_) => ProductInfoPage.research(
                                      product: product,
                                      repository: widget.repository,
                                      navigation: _shellNavigation,
                                    ),
                                  ),
                                ),
                            store: widget.store,
                            repository: widget.repository,
                            onOpenReport: _openReport,
                            sessionReports: List.unmodifiable(
                              _comparisonReports,
                            ),
                          ),
                          4 => LibraryPage(
                            saved: false,
                            showTitle: desktop,
                            store: widget.store,
                            refreshKey: _refreshKey,
                            onOpenReport: _openReport,
                            onLookup: () => _lookup(true),
                            onChanged: _changed,
                          ),
                          5 => InsightsPage(
                            controller: _insightController,
                            embedded: true,
                          ),
                          6 => SourcesPage(embedded: true, onBack: _sourceBack),
                          _ => LibraryPage(
                            saved: true,
                            store: widget.store,
                            refreshKey: _refreshKey,
                            onOpenReport: _openReport,
                            onLookup: () => _lookup(true),
                            onChanged: _changed,
                          ),
                        },
                      ),
                    ),
                    Visibility(
                      visible: _searching,
                      maintainState: true,
                      maintainAnimation: true,
                      maintainSize: true,
                      maintainFocusability: true,
                      child: TickerMode(
                        enabled: _searching,
                        child: ScaffoldMessenger(
                          child: ProductSearchPage(
                            resultNavigation: _shellNavigation,
                            active: _searching,
                            repository: widget.repository,
                            focusNode: _searchFocus,
                            autofocus: false,
                            onClose: _closeSearch,
                            onOpenReport: (report) =>
                                _openReport(report, record: true),
                            onEnterLabel: () {
                              _closeSearch();
                              _selectTab(1);
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                bottomNavigationBar:
                    desktop ||
                        (_tab >= 4 && !_searching) ||
                        MediaQuery.viewInsetsOf(context).bottom > 0
                    ? null
                    : MobileNavigation(
                        selectedIndex: _tab >= 0 && _tab < 4 ? _tab : -1,
                        onDestinationSelected: _selectTab,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
