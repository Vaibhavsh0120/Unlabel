part of 'compare_page.dart';

class _ProductPicker extends StatefulWidget {
  const _ProductPicker({
    required this.query,
    required this.store,
    required this.repository,
    required this.side,
    required this.sessionReports,
  });
  final LocalStore store;
  final UnlabelRepository repository;
  final String side, query;
  final List<ProductReport> sessionReports;
  @override
  State<_ProductPicker> createState() => _ProductPickerState();
}

class _ProductPickerState extends State<_ProductPicker> {
  final _input = TextEditingController();
  final _form = GlobalKey<FormState>();
  List<LocalReport> _items = [];
  bool _loading = true;
  bool _fetching = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
    if (widget.query.isNotEmpty) {
      _input.text = widget.query;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _query == widget.query) _search();
      });
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final saved = await widget.store.saved();
      final history = await widget.store.history();
      final seen = <String>{};
      final liveReports = {
        for (final report in widget.sessionReports) report.id: report,
      };
      if (mounted) {
        setState(
          () => _items = [...saved, ...history]
              .where((item) => seen.add(item.id))
              .map((item) {
                // Match the exact stored report, never just its barcode. Clearing
                // both lists also removes access to session confirmations.
                final candidate = liveReports[item.id];
                final live =
                    candidate != null &&
                        jsonEncode(candidate.raw) == jsonEncode(item.report.raw)
                    ? candidate
                    : null;
                return live == null
                    ? item
                    : LocalReport(
                        id: item.id,
                        report: live,
                        storedAt: item.storedAt,
                      );
              })
              .toList(),
        );
      }
    } on AppFailure catch (error) {
      if (mounted) setState(() => _error = error.userMessage);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Your library could not be read. You can still search the catalogue.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  final _catalogue = <SearchCandidate>[];
  final _listings = <ResearchedCandidate>[];
  String? _catalogueCursor, _listingCursor;
  bool _searched = false;
  int _generation = 0;

  String get _query => _input.text.trim();
  bool get _byName =>
      _query.isNotEmpty && !RegExp(r'^[0-9]+$').hasMatch(_query);

  void _changed(String value) {
    setState(() {
      _generation++;
      _catalogue.clear();
      _listings.clear();
      _catalogueCursor = _listingCursor = _error = null;
      _searched = _fetching = false;
    });
  }

  Future<void> _search({bool more = false}) async {
    if (_fetching || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    if (!_byName) return _open(barcode: _query);
    final generation = ++_generation;
    final query = _query;
    setState(() {
      _fetching = true;
      _error = null;
      if (!more) {
        _catalogue.clear();
        _listings.clear();
        _catalogueCursor = _listingCursor = null;
      }
    });
    Future<void> load(bool listing) async {
      final cursor = listing ? _listingCursor : _catalogueCursor;
      if (more && cursor == null) return;
      try {
        if (listing) {
          final page = await widget.repository.searchResearch(
            query,
            cursor: cursor,
          );
          if (!mounted || generation != _generation) return;
          _listings.addAll(page.candidates);
          _listingCursor = page.nextCursor;
          if (page.status == 'unavailable') {
            _error = 'Website listings are unavailable.';
          }
        } else {
          final page = await widget.repository.search(query, cursor: cursor);
          if (!mounted || generation != _generation) return;
          _catalogue.addAll(page.candidates);
          _catalogueCursor = page.nextCursor;
          if (page.status == 'unavailable') {
            _error = 'The barcode catalogue is unavailable.';
          }
        }
      } catch (_) {
        if (mounted && generation == _generation) {
          _error = 'Some results could not be loaded. Try searching again.';
        }
      }
    }

    await Future.wait([load(false), load(true)]);
    if (mounted && generation == _generation) {
      setState(() {
        _searched = true;
        _fetching = false;
      });
    }
  }

  Future<void> _open({String? barcode, String? entryId}) async {
    if (_fetching) return;
    final generation = ++_generation;
    setState(() {
      _fetching = true;
      _error = null;
    });
    try {
      late final ComparisonProduct product;
      if (entryId != null) {
        product = ComparisonProduct.listing(
          await widget.repository.loadResearchProduct(entryId),
        );
      } else {
        try {
          product = ComparisonProduct.report(
            await widget.repository.loadReport(barcode!),
          );
        } on AppFailure catch (failure) {
          if (failure.kind != 'not_found' ||
              !mounted ||
              generation != _generation) {
            rethrow;
          }
          final matches = await widget.repository.researchByBarcode(barcode!);
          if (!mounted || generation != _generation) return;
          final exact = matches.where(
            (item) =>
                item.barcode == barcode && item.eligibility == 'exact_sku',
          );
          if (exact.isEmpty) rethrow;
          setState(() {
            _listings
              ..clear()
              ..addAll(exact);
            _searched = true;
          });
          return;
        }
      }
      if (mounted &&
          generation == _generation &&
          ModalRoute.isCurrentOf(context) == true) {
        Navigator.pop(context, product);
      }
    } on AppFailure catch (error) {
      if (mounted && generation == _generation) {
        setState(() => _error = error.userMessage);
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = 'The product could not be loaded. Please try again.',
        );
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _fetching = false);
      }
    }
  }

  Widget _match(String name, List<String?> details, VoidCallback select) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(name),
        subtitle: Text(
          details.nonNulls
              .where(
                (s) =>
                    s.isNotEmpty &&
                    !name.toLowerCase().contains(s.toLowerCase()),
              )
              .toSet()
              .join(' · '),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        minVerticalPadding: 14,
        trailing: const Icon(Icons.add_circle_outline),
        onTap: _fetching ? null : select,
      );

  @override
  Widget build(BuildContext context) {
    final local = _items.where((item) {
      final report = item.report;
      return [
        report.name,
        report.brand,
        report.barcode,
        report.variant,
      ].nonNulls.join(' ').toLowerCase().contains(_query.toLowerCase());
    }).toList();
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      title: Text('Choose product ${widget.side}'),
      scrollable: true,
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Form(
              key: _form,
              child: TextFormField(
                controller: _input,
                onChanged: _changed,
                autovalidateMode: AutovalidateMode.onUnfocus,
                textInputAction: TextInputAction.search,
                maxLength: 128,
                decoration: InputDecoration(
                  labelText: 'Name, brand or barcode',
                  counterText: '',
                  errorMaxLines: 4,
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _input.clear();
                            _changed('');
                          },
                        ),
                ),
                validator: (value) => _query.isEmpty
                    ? 'Enter a name, brand or barcode.'
                    : _byName
                    ? _query.length >= 2
                          ? null
                          : 'Enter at least two characters.'
                    : RegExp(r'^(?:[0-9]{8}|[0-9]{12,14})$').hasMatch(_query)
                    ? null
                    : 'Enter an 8, 12, 13 or 14 digit barcode.',
                onFieldSubmitted: (_) => _search(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _fetching ? null : _search,
              icon: _fetching
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      _query.isEmpty || _byName
                          ? Icons.search
                          : Icons.qr_code_scanner,
                    ),
              label: Text(
                _fetching
                    ? 'Looking up…'
                    : _query.isEmpty || _byName
                    ? 'Search catalogue'
                    : 'Look up barcode',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (_searched &&
                _catalogue.isEmpty &&
                _listings.isEmpty &&
                !_fetching) ...[
              const SizedBox(height: 12),
              const Text(
                'No results to show. Try a shorter name or a barcode.',
              ),
            ],
            if (_listings.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Dated website listings',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final item in _listings)
                _match(item.name, [
                  item.brand,
                  item.variant,
                  item.quantity,
                  item.barcode,
                  item.coverage,
                  Uri.parse(item.source.url).host,
                ], () => _open(entryId: item.entryId)),
            ],
            if (_catalogue.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Barcode catalogue',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final item in _catalogue)
                _match(item.name, [
                  item.brand,
                  item.quantity,
                  item.barcode,
                ], () => _open(barcode: item.barcode)),
            ],
            if (_catalogueCursor != null || _listingCursor != null)
              TextButton(
                onPressed: _fetching ? null : () => _search(more: true),
                child: const Text('More results'),
              ),
            if (local.isNotEmpty || _query.isEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Your saved and recent products',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (_loading)
                const BusyNotice('Loading your library…')
              else if (_items.isEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Your library is empty. Search above to add a product.',
                ),
              ] else
                for (final item in local)
                  _match(
                    item.report.name,
                    [
                      item.report.brand,
                      item.report.quantity,
                      item.report.basisLabel,
                    ],
                    () => Navigator.pop(
                      context,
                      ComparisonProduct.report(item.report),
                    ),
                  ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
