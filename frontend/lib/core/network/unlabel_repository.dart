import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/app_failure.dart';
import '../models/label_draft.dart';
import '../models/product_report.dart';
import '../models/sourced_comparison.dart';
import '../models/researched_product.dart';
import '../models/extracted_label.dart';
import '../models/product_supplements.dart';
import 'scanner_auth.dart';

export '../models/app_failure.dart';
export '../models/label_draft.dart';
export '../models/product_report.dart';
export '../models/sourced_comparison.dart';
export '../models/researched_product.dart';
export '../models/extracted_label.dart';
export '../models/product_supplements.dart';

class UnlabelRepository {
  UnlabelRepository({
    required String baseUrl,
    http.Client? client,
    ScannerAuth auth = const UnavailableScannerAuth(),
    this.timeout = const Duration(seconds: 15),
    this.authTimeout = const Duration(seconds: 8),
    this.maxResponseBytes = 2 * 1024 * 1024,
    DateTime Function()? clock,
    bool allowLocalHttp = kDebugMode,
  }) : _client = client ?? http.Client(),
       // ignore: prefer_initializing_formals
       _auth = auth,
       _clock = clock ?? DateTime.now,
       _base = _validateBase(baseUrl, allowLocalHttp);
  final http.Client _client;
  final ScannerAuth _auth;
  final Uri _base;
  final DateTime Function() _clock;
  final Duration timeout;
  final Duration authTimeout;
  final int maxResponseBytes;
  JsonMap? _metadata;
  DateTime? _metadataAt;
  Future<JsonMap>? _metadataPending;
  bool _closed = false;
  late final _searchCache = _PublicReadCache<SearchPage>(
    ttl: const Duration(seconds: 60),
    maxEntries: 20,
    clock: _clock,
  );
  late final _reportCache = _PublicReadCache<ProductReport>(
    ttl: const Duration(minutes: 5),
    maxEntries: 40,
    clock: _clock,
  );
  late final _researchSearchCache = _PublicReadCache<ResearchSearchPage>(
    ttl: const Duration(seconds: 60),
    maxEntries: 20,
    clock: _clock,
  );
  late final _researchDetailCache = _PublicReadCache<ResearchedProduct>(
    ttl: const Duration(minutes: 5),
    maxEntries: 40,
    clock: _clock,
  );

  void _ensureOpen() {
    if (_closed) {
      throw const AppFailure('closed', 'This service connection has closed.');
    }
  }

  Future<List<Map<String, dynamic>>> notifications() async {
    final value = await _request('GET', '/v1/notifications');
    final items = value['items'];
    if (value['schema_version'] != '1' ||
        items is! List ||
        items.length > 20 ||
        items.any((v) => v is! Map<String, dynamic>)) {
      throw const AppFailure(
        'notification_format',
        'App updates could not be read. Please try again.',
      );
    }
    return items.cast<Map<String, dynamic>>();
  }

  Future<JsonMap> notificationPushConfig() =>
      _request('GET', '/v1/notifications/push-config');
  Future<void> notificationSubscription(
    JsonMap subscription, {
    required bool enabled,
  }) async {
    final token = await _auth.token();
    if (token == null) {
      throw const AppFailure(
        'notification_auth',
        'The reminder could not connect. Please try again.',
      );
    }
    await _request(
      'POST',
      '/v1/notifications/subscription',
      token: token,
      body: {'subscription': subscription, 'enabled': enabled},
    );
  }

  Future<void> testNotification(JsonMap subscription) async {
    final token = await _auth.token();
    if (token == null) {
      throw const AppFailure(
        'notification_auth',
        'The test could not connect. Please try again.',
      );
    }
    await _request(
      'POST',
      '/v1/notifications/test',
      token: token,
      body: subscription,
    );
  }

  Future<JsonMap> _serviceMetadata() async {
    _ensureOpen();
    if (_metadataAt == null ||
        _clock().difference(_metadataAt!) >= const Duration(minutes: 5)) {
      _metadata = null;
    }
    final metadata =
        _metadata ??
        await (_metadataPending ??= _loadMetadata().whenComplete(
          () => _metadataPending = null,
        ));
    _ensureOpen();
    return metadata;
  }

  Future<void> _requireCapability(String capability) async {
    final metadata = await _serviceMetadata();
    final capabilities = metadata['capabilities'] as JsonMap;
    if (capabilities[capability] != true) {
      throw AppFailure(
        'unsupported_feature',
        capability == 'catalogue_search'
            ? 'Product search is not available on this service yet. Photograph the barcode or package label.'
            : capability == 'comparison'
            ? 'Sourced comparison is not available on this service yet. Your product selections are kept.'
            : capability == 'research_catalogue'
            ? 'Sourced product information is not available on this service yet. Search again after the service is updated.'
            : capability == 'ai_extraction'
            ? 'Automatic cloud reading is unavailable. Reading on this device instead.'
            : 'Label reports are not available on this service yet. Please update the service configuration.',
      );
    }
  }

  Future<JsonMap> _loadMetadata() async {
    final value = await _request('GET', '/v1/meta');
    if (value['api_major'] != 1 ||
        value['contract_schema'] != '1' ||
        value['report_version'] != 'label-report-v1' ||
        value['capabilities'] is! JsonMap) {
      throw const AppFailure(
        'incompatible_service',
        'This service uses an incompatible app contract. Please check the service configuration.',
      );
    }
    if (!_closed) {
      _metadata = value;
      _metadataAt = _clock();
    }
    return value;
  }

  static Uri _validateBase(String url, bool allowLocalHttp) {
    final uri = Uri.tryParse(url.trim());
    final loopback =
        uri != null &&
        const ['localhost', '127.0.0.1', '::1', '[::1]'].contains(uri.host);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !(uri.path.isEmpty || uri.path == '/') ||
        !(uri.scheme == 'https' ||
            (allowLocalHttp && loopback && uri.scheme == 'http'))) {
      throw const AppFailure(
        'configuration',
        'The app’s service address is not configured correctly.',
      );
    }
    return uri;
  }

  Future<SearchPage> search(String query, {String? cursor}) async {
    final text = query.trim();
    if (text.length < 2 || text.length > 128) {
      throw const AppFailure(
        'invalid_input',
        'Enter 2 to 128 characters from the product name or brand.',
      );
    }
    await _requireCapability('catalogue_search');
    return _searchCache.read(
      jsonEncode([text, cursor]),
      () async => SearchPage.fromJson(
        await _request(
          'GET',
          '/v1/catalogue/search',
          query: {'q': text, 'limit': '10', 'cursor': ?cursor},
        ),
      ),
      cacheable: (page) => page.status != 'unavailable',
    );
  }

  Future<CatalogueClaimCheck> catalogueClaims(
    String barcode,
    List<String> claims,
  ) async {
    if (!validProductBarcode(barcode) ||
        claims.isEmpty ||
        claims.length > 16 ||
        claims.any((text) => text.trim().isEmpty || text.length > 256)) {
      throw const AppFailure(
        'invalid_input',
        'Choose a product and readable front claims first.',
      );
    }
    return CatalogueClaimCheck.fromJson(
      await _request(
        'POST',
        '/v1/claims/catalogue-check',
        readOnly: true,
        body: {'barcode': barcode, 'claims': claims},
      ),
      barcode,
      claims,
    );
  }

  Future<ProductReport> loadReport(String barcode) async {
    final code = barcode.trim();
    if (!RegExp(r'^(?:[0-9]{8}|[0-9]{12,14})$').hasMatch(code)) {
      throw const AppFailure(
        'invalid_input',
        'Enter an 8, 12, 13 or 14 digit barcode.',
      );
    }
    await _requireCapability('label_reports');
    return _reportCache.read(
      code,
      () async => ProductReport.fromJson(
        await _request('GET', '/v1/products/$code/report'),
      ),
      // Current-package checks belong only to their confirmed POST receipt.
      cacheable: (report) => report.isHistorical,
    );
  }

  /// Consent is obtained by the capture flow before calling this method.
  /// Cancellation stops this client's upload/response wait; the backend may
  /// already have begun reading a photo. The POST is never replayed here.
  Future<ExtractedLabel> extractPhotos(
    Map<int, Uint8List> photos, {
    Future<void>? abortTrigger,
  }) async {
    if (photos.isEmpty ||
        photos.length > 3 ||
        photos.keys.any((slot) => slot < 0 || slot > 2) ||
        photos.values.any((bytes) => bytes.isEmpty || bytes.length > 900000)) {
      throw const AppFailure(
        'invalid_photo',
        'Choose a clearer package photo.',
      );
    }
    await _untilCancelled(_requireCapability('ai_extraction'), abortTrigger);
    String? token;
    try {
      token = await _untilCancelled(
        Future<String?>.sync(_auth.token).timeout(authTimeout),
        abortTrigger,
      );
    } on AppFailure catch (failure) {
      if (failure.kind == 'cancelled') rethrow;
      throw const AppFailure(
        'authentication',
        'Automatic scanner access is unavailable. Try again.',
      );
    } catch (_) {
      throw const AppFailure(
        'authentication',
        'Automatic scanner access is unavailable. Try again.',
      );
    }
    if (token == null || token.isEmpty) {
      throw const AppFailure(
        'authentication',
        'Automatic scanner access is unavailable. Try again.',
      );
    }
    final result = await _request(
      'POST',
      '/v1/ai/extract',
      token: token,
      readOnly: true,
      abortTrigger: abortTrigger,
      requestTimeout: const Duration(seconds: 60),
      body: {
        'privacy_consent': true,
        if ((_metadata?['capabilities']
                as JsonMap?)?['ai_machine_observations'] ==
            true)
          'catalogue_contribution': 'machine-unverified-v1',
        'images': [
          for (final entry in photos.entries)
            {
              'slot': const ['front', 'back', 'barcode'][entry.key],
              'mime_type': 'image/png',
              'data_base64': base64Encode(entry.value),
            },
        ],
      },
    );
    if (result['status'] != 'extracted' || result['extraction'] is! JsonMap) {
      throw const AppFailure(
        'invalid_response',
        'The photo could not be read. Try a clearer photo.',
      );
    }
    final storage = result['storage'];
    if (storage != null &&
        (storage is! JsonMap || storage['status'] is! String)) {
      throw const AppFailure(
        'invalid_response',
        'The photo could not be read reliably. Try again.',
      );
    }
    if (result['contribution'] != null && result['contribution'] is! JsonMap) {
      throw const AppFailure(
        'invalid_response',
        'The label contribution status could not be read reliably.',
      );
    }
    return ExtractedLabel.fromJson(
      result['extraction'] as JsonMap,
      storageStatus: storage == null ? null : (storage as JsonMap)['status'],
      contribution: result['contribution'] is JsonMap
          ? result['contribution'] as JsonMap
          : null,
    );
  }

  Future<T> _untilCancelled<T>(
    Future<T> operation,
    Future<void>? abortTrigger,
  ) => abortTrigger == null
      ? operation
      : Future.any([
          operation,
          abortTrigger.then<T>((_) {
            throw const AppFailure('cancelled', 'Reading stopped.');
          }),
        ]);

  Future<List<ResearchedCandidate>> researchByBarcode(String code) async {
    if (!validProductBarcode(code)) return const [];
    final metadata = await _serviceMetadata();
    if ((metadata['capabilities'] as JsonMap)['research_catalogue'] != true) {
      return const [];
    }
    final direct = await _barcodeListings(code);
    // Some cameras report a UPC-A as 12 digits and others as EAN-13.
    // Try the equivalent leading-zero form only after an empty exact lookup.
    if (direct.isEmpty && code.length == 12) return _barcodeListings('0$code');
    return direct;
  }

  Future<List<ResearchedCandidate>> _barcodeListings(String code) async {
    final value = await _request(
      'GET',
      '/v1/researched/products/by-barcode/$code',
    );
    final candidates = value['candidates'];
    if (value['schema_version'] != '1' ||
        value['barcode'] != code ||
        candidates is! List ||
        candidates.length > 20) {
      throw const AppFailure(
        'invalid_response',
        'Product references could not be read.',
      );
    }
    return List.unmodifiable(
      candidates.map((v) => ResearchedCandidate.fromJson(v as JsonMap)),
    );
  }

  /// A dated source can accompany an old catalogue report. Never merge it
  /// into the report or choose between competing observations.
  Future<ResearchedProduct?> exactHistoricalListing(
    ProductReport report,
  ) async {
    final match = await historicalListing(report);
    return match != null && match.automatic ? match.product : null;
  }

  // A printed barcode may span several promotional sizes. Allow readers to
  // inspect the listing, but never auto-select it when the size is ambiguous.
  Future<({ResearchedProduct product, bool automatic})?> historicalListing(
    ProductReport report,
  ) async {
    final code = report.barcode;
    if (!report.isHistorical || code == null) return null;
    final fields = report.raw['resolved']?['fields'];
    if (fields is List &&
        fields.whereType<JsonMap>().any(
          (field) =>
              field['field'].toString().startsWith('identity.') &&
              const ['conflict', 'not_comparable'].contains(field['state']),
        )) {
      return null;
    }
    try {
      final candidates = await researchByBarcode(code);
      final matches = candidates.where(
        (item) => item.matchesExactBarcode(code),
      );
      if (matches.length != 1) return null;
      final candidate = matches.single;
      if (!candidate.hasNutrition && !candidate.hasIngredients) return null;
      final listing = await loadResearchProduct(candidate.entryId);
      final conflicts = listing.metadata['conflicts'];
      if (listing.entryId != candidate.entryId ||
          listing.barcode != candidate.barcode ||
          listing.match != 'exact_sku' ||
          listing.conflictFields.isNotEmpty) {
        return null;
      }
      // A reused code or a different pack size must not silently change the
      // product selected by the reader.
      String? pack(String? value) =>
          value?.toLowerCase().replaceAll(RegExp(r'\s+'), '');
      final mismatch =
          report.quantity != null &&
          pack(report.quantity) != pack(listing.quantity);
      final review =
          mismatch ||
          (conflicts is List && conflicts.isNotEmpty) ||
          (listing.metadata['pack_notice'] is String &&
              listing.tables.isNotEmpty);
      if (review && listing.metadata['pack_family'] is! String) return null;
      return (product: listing, automatic: !review);
    } on AppFailure {
      return null;
    }
  }

  Future<ResearchSearchPage> searchResearch(
    String query, {
    String? cursor,
  }) async {
    // Let the bulk search try the literal query. The smaller listing index
    // requires the spelling on the pack and does not expand common variants.
    final text = query
        .trim()
        // Keep the number in place. The index tokenizes ₹10 as 10.
        .replaceAllMapped(
          RegExp(
            r'\b(?:rs\.?|rupees?)\s*(\d+)\b|\b(\d+)\s*(?:rs\b\.?|rupees?\b)',
            caseSensitive: false,
          ),
          (match) => match[1] ?? match[2]!,
        )
        .replaceAll(
          RegExp(r'\b(?:protine|protien|proteins)\b', caseSensitive: false),
          'protein',
        )
        .replaceAll(
          RegExp(r'\bice\s*creams?\b', caseSensitive: false),
          'ice cream',
        )
        .replaceAll(RegExp(r'\bnamkeens\b', caseSensitive: false), 'namkeen')
        .replaceAll(RegExp(r'^gym$', caseSensitive: false), 'protein')
        .replaceAll(RegExp(r'^beverages?$', caseSensitive: false), 'drink')
        .replaceAll(RegExp(r'\bmaggie\b', caseSensitive: false), 'maggi')
        .replaceAll(
          RegExp(r'\b(?:biskit|bus[c]?uit|busicut)s?\b', caseSensitive: false),
          'biscuit',
        )
        .replaceAll(
          RegExp(r'^(?:cold|soft) drinks?$', caseSensitive: false),
          'cola',
        );
    if (text.length < 2 || text.length > 128) {
      throw const AppFailure(
        'invalid_input',
        'Enter 2 to 128 characters from the product name or brand.',
      );
    }
    final metadata = await _serviceMetadata();
    if ((metadata['capabilities'] as JsonMap)['research_catalogue'] != true) {
      return ResearchSearchPage.empty();
    }
    return _researchSearchCache.read(
      jsonEncode([text, cursor]),
      () async => ResearchSearchPage.fromJson(
        await _request(
          'GET',
          '/v1/researched/products/search',
          query: {'q': text, 'limit': '20', 'cursor': ?cursor},
        ),
      ),
      cacheable: (page) => page.status != 'unavailable',
    );
  }

  /// Only follow a reviewed pointer to a specific pack in this family.
  Future<ResearchedProduct?> packReference(ResearchedProduct product) async {
    final link = product.referencePack;
    if (link == null) return null;
    try {
      final other = await loadResearchProduct(link.id);
      if (other.entryId == link.id &&
          other.barcode == link.barcode &&
          other.quantity == link.quantity &&
          other.brand == product.brand &&
          other.metadata['pack_family'] == product.metadata['pack_family'] &&
          other.match == 'exact_sku' &&
          other.conflictFields.isEmpty &&
          other.tables.isNotEmpty) {
        return other;
      }
    } on AppFailure {
      // A missing reference must not hide the scanned wrapper.
    }
    return null;
  }

  Future<ResearchedProduct> loadResearchProduct(String entryId) async {
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(entryId)) {
      throw const AppFailure(
        'invalid_input',
        'This product reference is invalid. Search again.',
      );
    }
    await _requireCapability('research_catalogue');
    return _researchDetailCache.read(entryId, () async {
      JsonMap value;
      try {
        value = await _request('GET', '/v1/researched/products/$entryId');
      } on AppFailure catch (error) {
        if (error.kind == 'not_found') {
          throw const AppFailure(
            'not_found',
            'This product source is unavailable. Search again for the latest records.',
          );
        }
        rethrow;
      }
      if (value['status'] != 'found') {
        throw const AppFailure(
          'not_found',
          'This product source is unavailable. Search again for the latest records.',
        );
      }
      final product = ResearchedProduct.fromJson(value);
      if (product.entryId != entryId) {
        throw const AppFailure(
          'invalid_response',
          'The returned product does not match your selection. Search again.',
        );
      }
      return product;
    }, cacheable: (_) => true);
  }

  Future<ProductReport> checkLabel(LabelDraft draft) async {
    final payload = draft.toPayload(); // Validate before creating any identity.
    await _requireCapability('label_reports');
    String? token;
    try {
      if ((_metadata?['capabilities']
              as JsonMap?)?['community_contributions'] ==
          true) {
        token = await _auth.token().timeout(authTimeout, onTimeout: () => null);
      }
    } catch (_) {
      token = null;
    }
    // One POST only. An uncertain write is not replayed silently, including 401.
    return ProductReport.fromJson(
      await _request('POST', '/v1/reports/check', body: payload, token: token),
      confirmedComparisonObservation: payload['observation'] as JsonMap,
    );
  }

  /// Read-only supplements never enter persisted report/cache/library objects.
  Future<MachineProductLookup> machineProduct(String barcode) async {
    if (!validProductBarcode(barcode)) {
      return const MachineProductLookup([], []);
    }
    final metadata = await _serviceMetadata();
    if ((metadata['capabilities'] as JsonMap)['ai_machine_observations'] !=
        true) {
      return const MachineProductLookup([], []);
    }
    try {
      return MachineProductLookup.fromJson(
        await _request('GET', '/v1/ai/observations/$barcode'),
        barcode,
      );
    } on AppFailure catch (error) {
      if (error.kind == 'not_found') return const MachineProductLookup([], []);
      rethrow;
    }
  }

  Future<SourcedComparison> compare(
    ComparisonOption a,
    ComparisonOption b, {
    required String requestId,
    required String sessionId,
    required int revision,
  }) async {
    await _requireCapability('comparison');
    if (_metadata?['comparison_version'] != comparisonVersion) {
      throw const AppFailure(
        'unsupported_feature',
        'This service uses a different sourced comparison contract. Your product selections are kept.',
      );
    }
    final body = <String, dynamic>{
      'schema_version': '1',
      'client_request_id': requestId,
      'comparison_session_id': sessionId,
      'input_revision': revision,
      'a': a.input,
      'b': b.input,
    };
    if (comparisonRequestBytes(body) > 64 * 1024) {
      throw const AppFailure(
        'invalid_input',
        'These labels are too large to compare together. Choose a smaller label record.',
      );
    }
    final result = SourcedComparison.fromJson(
      await _request('POST', '/v1/reports/compare', body: body, readOnly: true),
    );
    result.requireRequest(a, b, requestId, sessionId, revision);
    return result;
  }

  Future<JsonMap> _request(
    String method,
    String path, {
    Map<String, String>? query,
    JsonMap? body,
    String? token,
    bool readOnly = false,
    Duration? requestTimeout,
    Future<void>? abortTrigger,
  }) async {
    _ensureOpen();
    final abort = Completer<void>();
    final uri = _base.replace(path: path, queryParameters: query);
    final request =
        http.AbortableRequest(method, uri, abortTrigger: abort.future)
          ..followRedirects = false
          ..headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    final cancelled = Completer<JsonMap>();
    abortTrigger?.then((_) {
      if (!abort.isCompleted) abort.complete();
      if (!cancelled.isCompleted) {
        cancelled.completeError(
          const AppFailure('cancelled', 'Reading stopped.'),
        );
      }
    });
    Future<JsonMap> send() async {
      // Let an already completed cancellation reach the abortable request
      // before sending any body bytes.
      if (abortTrigger != null) await Future<void>.value();
      if (abort.isCompleted) {
        throw const AppFailure('cancelled', 'Reading stopped.');
      }
      return _readResponse(request);
    }

    try {
      return await Future.any([
        send(),
        if (abortTrigger != null) cancelled.future,
      ]).timeout(requestTimeout ?? timeout);
    } on AppFailure {
      rethrow;
    } on http.RequestAbortedException {
      throw const AppFailure('cancelled', 'Reading stopped.');
    } on TimeoutException {
      throw AppFailure(
        'timeout',
        method == 'POST' && !readOnly
            ? 'The save took too long and may have completed. Retry to check the same submission.'
            : 'The service took too long. Check your connection and try again.',
      );
    } catch (_) {
      throw const AppFailure(
        'network',
        'We could not connect to the service. Check your connection and try again.',
      );
    } finally {
      if (!abort.isCompleted) abort.complete();
    }
  }

  Future<JsonMap> _readResponse(http.BaseRequest request) async {
    final response = await _client.send(request);
    if ((response.contentLength ?? 0) > maxResponseBytes) {
      await response.stream.listen((_) {}).cancel();
      throw const AppFailure(
        'response_too_large',
        'This report is too large to open safely in the app.',
      );
    }
    final bytes = <int>[];
    await for (final chunk in response.stream) {
      if (bytes.length + chunk.length > maxResponseBytes) {
        throw const AppFailure(
          'response_too_large',
          'This report is too large to open safely in the app.',
        );
      }
      bytes.addAll(chunk);
    }
    final code = response.statusCode;
    if (code == 404) {
      throw const AppFailure(
        'not_found',
        'This barcode needs more information. Photograph the front and back of the package.',
      );
    }
    if (code == 422 || code == 400) {
      throw const AppFailure(
        'invalid_input',
        'Check the entered facts or search text and try again. A search cursor may have expired after a catalogue update.',
      );
    }
    if (code == 429) {
      throw const AppFailure(
        'rate_limited',
        'The service is busy. Please wait before trying again.',
      );
    }
    if (code == 401 || code == 403) {
      throw const AppFailure(
        'authentication',
        'The automatic scanner identity is unavailable. Please try again.',
      );
    }
    if (code < 200 || code >= 300) {
      throw const AppFailure(
        'unavailable',
        'The service is temporarily unavailable. Please try again later.',
      );
    }
    try {
      final value = jsonDecode(utf8.decode(bytes));
      if (value is! Map<String, dynamic>) throw const FormatException();
      if (value['status'] == 'not_found' &&
          !value.containsKey('search_version')) {
        throw const AppFailure(
          'not_found',
          'This barcode needs more information. Photograph the front and back of the package.',
        );
      }
      return value;
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const AppFailure(
        'invalid_response',
        'The service returned data we could not read. Please try again.',
      );
    }
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _metadata = null;
    _metadataAt = null;
    _metadataPending = null;
    _searchCache.close();
    _reportCache.close();
    _researchSearchCache.close();
    _researchDetailCache.close();
    _client.close();
  }
}

/// Public validated DTOs only. Completed entries have a fixed expiry and LRU
/// bound; in-flight reads share a future and failures are never retained.
class _PublicReadCache<T> {
  _PublicReadCache({
    required this.ttl,
    required this.maxEntries,
    required this.clock,
  });

  final Duration ttl;
  final int maxEntries;
  final DateTime Function() clock;
  final _entries = <String, _PublicCacheEntry<T>>{};
  final _pending = <String, Future<T>>{};
  bool _closed = false;

  Future<T> read(
    String key,
    Future<T> Function() load, {
    required bool Function(T) cacheable,
  }) {
    final now = clock();
    _entries.removeWhere((_, entry) => !now.isBefore(entry.expiresAt));
    final cached = _entries.remove(key);
    if (cached != null) {
      _entries[key] = cached;
      return Future.value(cached.value);
    }
    final pending = _pending[key];
    if (pending != null) return pending;
    late final Future<T> operation;
    operation = Future<T>.sync(load)
        .then((value) {
          if (!_closed && cacheable(value)) {
            _entries[key] = _PublicCacheEntry(value, clock().add(ttl));
            while (_entries.length > maxEntries) {
              _entries.remove(_entries.keys.first);
            }
          }
          return value;
        })
        .whenComplete(() {
          if (identical(_pending[key], operation)) _pending.remove(key);
        });
    _pending[key] = operation;
    return operation;
  }

  void close() {
    _closed = true;
    _entries.clear();
    _pending.clear();
  }
}

class _PublicCacheEntry<T> {
  const _PublicCacheEntry(this.value, this.expiresAt);
  final T value;
  final DateTime expiresAt;
}
