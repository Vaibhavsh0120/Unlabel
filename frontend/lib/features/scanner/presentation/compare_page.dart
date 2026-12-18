import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/capture/automatic_label_reader.dart';
import '../../../core/capture/live_barcode_scanner.dart';
import '../../../core/layout/window_layout.dart';
import '../../../core/models/comparison_product.dart';
import '../../../core/network/unlabel_repository.dart';
import '../../../core/storage/local_store.dart';
import 'depth_artwork.dart';
import 'report_presentation.dart';
import 'scan_landing_page.dart';
import 'ui_components.dart';
import 'library_page.dart';

part 'comparison_picker.dart';

JsonMap _map(Object? value) => value is JsonMap ? value : {};
List<dynamic> _list(Object? value) => value is List ? value : const [];
String _basisKey(JsonMap basis, String? preparation) =>
    '${basis['kind']}:${basis['amount'] is num ? (basis['amount'] as num).toDouble() : null}:${basis['unit']}:$preparation';

bool _originalRowIsUsable(Object? value) {
  final row = _map(value);
  final basis = _map(row['basis']);
  final amount = basis['amount'];
  final unit = basis['unit'];
  final nutrient = row['nutrient'];
  final number = row['value'];
  return row['table_id'] is String &&
      RegExp(r'^[A-Za-z0-9][A-Za-z0-9._:-]{0,63}$').hasMatch(row['table_id']) &&
      const [
        'energy',
        'fat',
        'saturated_fat',
        'carbohydrates',
        'carbohydrates_total',
        'sugars',
        'added_sugars',
        'fibre',
        'protein',
        'sodium',
        'salt',
      ].contains(nutrient) &&
      const ['quantity', 'serving'].contains(basis['kind']) &&
      ((amount == null && unit == null && basis['kind'] == 'serving') ||
          (amount is num &&
              amount.isFinite &&
              amount > 0 &&
              amount <= 100000 &&
              const ['g', 'mL'].contains(unit))) &&
      const ['as_sold', 'as_prepared'].contains(row['preparation']) &&
      (number == null ||
          (number is num &&
              number.isFinite &&
              number >= 0 &&
              number <= 1000000)) &&
      (nutrient == 'energy'
          ? const ['kcal', 'kJ'].contains(row['unit'])
          : const ['g', 'mg', 'ug'].contains(row['unit']));
}

void _addValue(
  Map<String, ComparisonValue> values,
  String name,
  ComparisonValue value,
) {
  final previous = values[name];
  values[name] = previous == null
      ? value
      : previous.conflict ||
            value.conflict ||
            previous.value != value.value ||
            previous.unit != value.unit ||
            previous.prefix != value.prefix
      ? const ComparisonValue(null, null, conflict: true)
      : previous;
}

String _amountText(double amount) {
  final rounded = formatNumber(amount);
  return amount != 0 && rounded == '0'
      ? amount.toStringAsPrecision(3)
      : rounded;
}

class ComparisonValue {
  const ComparisonValue(
    this.value,
    this.unit, {
    this.conflict = false,
    this.prefix = '',
  });
  final double? value;
  final String? unit;
  final bool conflict;
  final String prefix;
  String get label => conflict
      ? 'Conflicting values'
      : value == null
      ? 'Unknown'
      : '$prefix${_amountText(value!)} ${unit ?? ''}'.trim();
}

/// The two products keep their own original table context. No serving size,
/// preparation, mass/volume conversion or whole-product ranking is inferred.
class ComparisonTable {
  const ComparisonTable({
    required this.id,
    required this.basis,
    required this.preparation,
    required this.values,
    this.referenceOnly = false,
    this.sourceLabel,
  });
  final String id;
  final JsonMap basis;
  final String? preparation;
  final Map<String, ComparisonValue> values;
  final bool referenceOnly;
  final String? sourceLabel;
  String get label =>
      [?sourceLabel, basisDescription(basis, preparation)].join(' · ');
  String get shortLabel => label.split(' · ').first;

  bool compatibleWith(ComparisonTable other) =>
      !referenceOnly &&
      !other.referenceOnly &&
      const ['quantity', 'serving'].contains(basis['kind']) &&
      basis['kind'] == other.basis['kind'] &&
      basis['amount'] is num &&
      other.basis['amount'] is num &&
      basis['amount'] == other.basis['amount'] &&
      const ['g', 'mL'].contains(basis['unit']) &&
      basis['unit'] == other.basis['unit'] &&
      const ['as_sold', 'as_prepared'].contains(preparation) &&
      preparation == other.preparation;
}

List<ComparisonTable> comparisonTables(ProductReport report) {
  final grouped = <String, (JsonMap, String?, Map<String, ComparisonValue>)>{};
  if (report.isHistorical) {
    for (final item in _list(report.raw['resolved_nutrients'])) {
      final field = _map(item);
      final basis = _map(field['basis']);
      if (basis.isEmpty) continue;
      final prep = field['preparation'] is String
          ? field['preparation'] as String
          : null;
      final key = _basisKey(basis, prep);
      final entry = grouped.putIfAbsent(key, () => (basis, prep, {}));
      final name = (field['field'] as String).split('.').last;
      final selected = const [
        'single_source',
        'agreement',
      ].contains(field['state']);
      _addValue(
        entry.$3,
        name,
        ComparisonValue(
          selected && field['value'] is num
              ? (field['value'] as num).toDouble()
              : null,
          field['unit'] as String?,
          conflict: field['state'] == 'conflict',
        ),
      );
    }
  } else {
    final rows = _map(report.raw['nutrition'])['original_rows'];
    // The existing report reader validates normalized tables. This screen also
    // checks the original rows before using their unconverted values.
    if (rows is! List ||
        rows.length > 64 ||
        !rows.every(_originalRowIsUsable)) {
      return [];
    }
    for (final item in rows) {
      final row = _map(item);
      final basis = _map(row['basis']);
      final prep = row['preparation'] as String?;
      final key = '${row['table_id']}:${_basisKey(basis, prep)}';
      final entry = grouped.putIfAbsent(key, () => (basis, prep, {}));
      final name = row['nutrient'] as String?;
      if (name == null) continue;
      final value = row['value'] is num
          ? (row['value'] as num).toDouble()
          : null;
      final unit = row['unit'] as String?;
      _addValue(entry.$3, name, ComparisonValue(value, unit));
    }
  }
  return [
    for (final entry in grouped.entries)
      ComparisonTable(
        id: entry.key,
        basis: entry.value.$1,
        preparation: entry.value.$2,
        values: entry.value.$3,
      ),
  ];
}

/// Listings can be read side by side, but never enter the comparison API
/// or participate in local subtraction. Keep qualifiers and conflicts intact.
List<ComparisonTable> listingTables(ResearchedProduct product) {
  final conflicts = {
    ...product.conflictFields,
    for (final item in _list(product.metadata['conflicts']))
      if (_map(item)['field'] is String) _map(item)['field'] as String,
  };
  final wrapper = product.wrapperRows;
  final tables = product.tables.indexed.map((entry) {
    final table = entry.$2;
    final values = <String, ComparisonValue>{};
    for (final row in (table['rows'] as List).cast<JsonMap>()) {
      final name = row['nutrient'] as String;
      final conflict = conflicts.any(
        (key) => key == 'nutrition' || key == name || key.endsWith('.$name'),
      );
      final prefix = switch (row['qualifier']) {
        'less_than' => '< ',
        'less_than_or_equal' => '≤ ',
        'greater_than' => '> ',
        'greater_than_or_equal' => '≥ ',
        'approximate' => '≈ ',
        _ => '',
      };
      _addValue(
        values,
        name,
        ComparisonValue(
          conflict || row['qualifier'] == 'unknown'
              ? null
              : (row['value'] as num?)?.toDouble(),
          row['unit'] as String?,
          conflict: conflict,
          prefix: prefix,
        ),
      );
    }
    return ComparisonTable(
      id: 'listing-${entry.$1}',
      sourceLabel: wrapper.isEmpty ? null : 'Retailer',
      basis: _map(table['basis']),
      preparation: table['preparation'] as String?,
      values: values,
      referenceOnly: true,
    );
  }).toList();
  if (wrapper.isNotEmpty) {
    tables.insert(
      0,
      ComparisonTable(
        id: 'wrapper',
        sourceLabel: 'Wrapper',
        basis: const {'kind': 'quantity', 'amount': 100, 'unit': 'g'},
        preparation: 'unknown',
        referenceOnly: true,
        values: {
          for (final row in wrapper)
            row['nutrient'] as String: ComparisonValue(
              (row['value'] as num).toDouble(),
              row['unit'] as String,
              prefix: '≈ ',
            ),
        },
      ),
    );
  }
  return tables;
}

class NutritionComparison {
  const NutritionComparison({
    required this.name,
    required this.left,
    required this.right,
    required this.compatible,
    this.sourcedDifference,
    this.sourcedSummary,
  });
  final String name;
  final ComparisonValue left;
  final ComparisonValue right;
  final bool compatible;
  final double? sourcedDifference;
  final String? sourcedSummary;
  double? get difference =>
      sourcedDifference ??
      (compatible && left.value != null && right.value != null
          ? right.value! - left.value!
          : null);
  String get summary {
    if (sourcedSummary != null) return sourcedSummary!;
    final delta = difference;
    if (left.conflict || right.conflict) {
      return 'Conflicting facts need correction';
    }
    if (left.value == null || right.value == null) {
      return 'More label information needed';
    }
    if (!compatible) return 'Different units or table basis';
    if (delta == 0) return 'Same amount';
    return '${_amountText(delta!.abs())} ${left.unit} more in ${delta > 0 ? 'B' : 'A'}';
  }
}

List<NutritionComparison> compareTables(
  ComparisonTable? left,
  ComparisonTable? right,
) {
  final names = <String>{
    'sugars',
    'protein',
    'fibre',
    'sodium',
    'energy',
    ...?left?.values.keys,
    ...?right?.values.keys,
  };
  return [
    for (final name in names)
      NutritionComparison(
        name: name,
        left: left?.values[name] ?? const ComparisonValue(null, null),
        right: right?.values[name] ?? const ComparisonValue(null, null),
        compatible:
            left != null &&
            right != null &&
            left.compatibleWith(right) &&
            left.values[name]?.unit != null &&
            left.values[name]?.unit == right.values[name]?.unit,
      ),
  ];
}

class ComparePage extends StatefulWidget {
  const ComparePage({
    required this.store,
    required this.repository,
    this.barcodeScannerFactory,
    this.onOpenReport,
    this.onOpenListing,
    this.initialProduct,
    this.sessionReports = const [],
    super.key,
  });
  final LocalStore store;
  final UnlabelRepository repository;
  final LiveBarcodeScanner Function()? barcodeScannerFactory;
  final ValueChanged<ProductReport>? onOpenReport;
  final ValueChanged<ResearchedProduct>? onOpenListing;
  final ComparisonProduct? initialProduct;
  final List<ProductReport> sessionReports;
  @override
  State<ComparePage> createState() => _ComparePageState();
}

class _ComparePageState extends State<ComparePage> {
  final _products = <ComparisonProduct?>[null, null];
  final _options = <ComparisonProduct, ResearchedProduct>{};
  bool get _hasListing => _products.any((p) => p?.listing != null);

  @override
  void initState() {
    super.initState();
    if (widget.initialProduct case final product?) _setProduct(0, product);
  }

  void _setProduct(int index, ComparisonProduct? product) {
    _options.remove(_products[index]);
    _products[index] = product;
    _tableIds[index] = _tables(index).firstOrNull?.id;
    final report = product?.report;
    _sourceOptions[index] = report == null
        ? []
        : sourcedComparisonOptions(report);
    _sourceIds[index] = _sourceOptions[index].firstOrNull?.id;
    if (product != null &&
        (report?.isHistorical == true ||
            product.listing?.referencePack != null) &&
        _tableIds[index] == null &&
        _sourceIds[index] == null) {
      unawaited(_findMissingTable(product));
    }
  }

  Future<void> _findMissingTable(ComparisonProduct original) async {
    final repository = widget.repository;
    final match = original.report == null
        ? null
        : await repository.historicalListing(original.report!);
    final listing = original.listing == null
        ? match?.product
        : await repository.packReference(original.listing!);
    if (!mounted ||
        repository != widget.repository ||
        listing == null ||
        listingTables(listing).isEmpty) {
      return;
    }
    // A swap can move the original selection during the request. Clearing,
    // replacing it or switching accounts must invalidate the result.
    final index = _products.indexWhere((p) => identical(p, original));
    if (index < 0) return;
    if (match?.automatic != true) {
      setState(() => _options[original] = listing);
      return;
    }
    if (_products[1 - index]?.listing?.entryId == listing.entryId) return;
    _setProduct(index, ComparisonProduct.listing(listing));
    await _compare();
  }

  void _clear() {
    _setProduct(0, null);
    _setProduct(1, null);
    _compare();
  }

  List<ComparisonTable> _tables(int index) {
    final product = _products[index];
    if (product == null) return const [];
    if (product.report case final report?) return comparisonTables(report);
    return listingTables(product.listing!);
  }

  final _tableIds = <String?>[null, null];
  final _sourceIds = <String?>[null, null];
  final _sourceOptions = <List<ComparisonOption>>[[], []];
  String _sessionId = newSubmissionId();
  int _inputRevision = 0;
  bool _comparing = false;
  SourcedComparison? _sourced;
  String? _comparisonError;

  @override
  void didUpdateWidget(ComparePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store != widget.store ||
        oldWidget.repository != widget.repository) {
      _inputRevision++;
      _sessionId = newSubmissionId();
      _products.fillRange(0, 2, null);
      _options.clear();
      _tableIds.fillRange(0, 2, null);
      _sourceIds.fillRange(0, 2, null);
      _sourceOptions[0] = [];
      _sourceOptions[1] = [];
      _sourced = null;
      _comparisonError = null;
      _comparing = false;
    } else if (widget.initialProduct != oldWidget.initialProduct &&
        widget.initialProduct != null &&
        !_products.any((product) => product?.id == widget.initialProduct!.id)) {
      final slot = _products[0] == null ? 0 : 1;
      _setProduct(slot, widget.initialProduct);
      _compare();
    }
  }

  @override
  void dispose() {
    _inputRevision++;
    super.dispose();
  }

  ComparisonOption? _source(int index) {
    return _sourceOptions[index]
        .where((option) => option.id == _sourceIds[index])
        .firstOrNull;
  }

  Future<void> _compare() async {
    final revision = ++_inputRevision;
    final a = _source(0), b = _source(1);
    setState(() {
      _sourced = null;
      _comparisonError = null;
      _comparing = a != null && b != null;
    });
    if (a == null || b == null) return;
    try {
      final result = await widget.repository.compare(
        a,
        b,
        requestId: newSubmissionId(),
        sessionId: _sessionId,
        revision: revision,
      );
      if (mounted && revision == _inputRevision) {
        setState(() => _sourced = result);
      }
    } on AppFailure catch (error) {
      if (mounted && revision == _inputRevision) {
        setState(() => _comparisonError = error.userMessage);
      }
    } catch (_) {
      if (mounted && revision == _inputRevision) {
        setState(
          () => _comparisonError =
              'The sourced amounts could not be compared. Please try again.',
        );
      }
    } finally {
      if (mounted && revision == _inputRevision) {
        setState(() => _comparing = false);
      }
    }
  }

  Future<void> _choose(int index, {String query = ''}) async {
    final store = widget.store;
    final repository = widget.repository;
    final selected = await showDialog<ComparisonProduct>(
      context: context,
      builder: (_) => _ProductPicker(
        query: query,
        store: widget.store,
        repository: widget.repository,
        barcodeScannerFactory: widget.barcodeScannerFactory,
        side: index == 0 ? 'A' : 'B',
        sessionReports: widget.sessionReports,
      ),
    );
    if (selected == null ||
        !mounted ||
        store != widget.store ||
        repository != widget.repository) {
      return;
    }
    final other = _products[1 - index];
    if (other != null && other.id == selected.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choose a different product for comparison.'),
        ),
      );
      return;
    }
    _setProduct(index, selected);
    _compare();
  }

  ComparisonTable? _table(int index) {
    return _tables(index)
        .where((table) => table.id == _tableIds[index])
        .firstOrNull;
  }

  void _swap() {
    setState(() {
      final first = _products[0];
      _products[0] = _products[1];
      _products[1] = first;
      final firstId = _tableIds[0];
      _tableIds[0] = _tableIds[1];
      _tableIds[1] = firstId;
      final source = _sourceIds[0];
      _sourceIds[0] = _sourceIds[1];
      _sourceIds[1] = source;
      final options = _sourceOptions[0];
      _sourceOptions[0] = _sourceOptions[1];
      _sourceOptions[1] = options;
    });
    _compare();
  }

  @override
  Widget build(BuildContext context) {
    final both = _products.every((report) => report != null);
    final theme = Theme.of(context);
    final left = _table(0), right = _table(1);
    final comparisons = compareTables(left, right)
        .where(
          (row) =>
              row.left.value != null ||
              row.right.value != null ||
              row.left.conflict ||
              row.right.conflict,
        )
        .toList();
    // Keep mismatches visible. Only collapse rows with no facts on either side.
    final paired = [
      ...comparisons.where(
        (row) => row.left.value != null && row.right.value != null,
      ),
      ...comparisons.where(
        (row) => row.left.value == null || row.right.value == null,
      ),
    ];
    final sourcePair = _source(0) != null && _source(1) != null;
    final started = _products.any((product) => product != null);
    return PageBody(
      children: [
        if (!started)
          const _CompareIntro()
        else
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                'Compare products',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Wrap(
                spacing: 4,
                children: [
                  if (both)
                    TextButton.icon(
                      onPressed: _swap,
                      icon: const Icon(Icons.swap_horiz),
                      label: const Text('Swap'),
                    ),
                  TextButton.icon(
                    onPressed: _clear,
                    icon: const Icon(Icons.close),
                    label: const Text('Clear'),
                  ),
                ],
              ),
            ],
          ),
        if (started && !both)
          Text(
            'Choose the other product to see both labels together.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final stack =
                constraints.maxWidth < 280 ||
                MediaQuery.textScalerOf(context).scale(16) > 22;
            final compact =
                !stack &&
                (!WindowLayout.desktop(context) || constraints.maxWidth < 880);
            final inset = EdgeInsets.symmetric(
              horizontal: compact ? (constraints.maxWidth < 320 ? 10 : 14) : 22,
              vertical: compact ? 12 : 18,
            );
            final cardWidth = stack
                ? constraints.maxWidth
                : (constraints.maxWidth - 12) / 2;
            final rows = [
              for (var index = 0; index < 2; index++)
                _cardRows(
                  index,
                  compact: compact,
                  stacked: stack,
                  contentWidth: cardWidth - inset.horizontal,
                ),
            ];
            if (stack) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final index in [0, 1]) ...[
                    if (index == 1) const SizedBox(height: 12),
                    _cardShell(
                      index,
                      child: Padding(
                        padding: inset,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: rows[index],
                        ),
                      ),
                    ),
                  ],
                ],
              );
            }
            // Each pair of cells shares the taller cell's actual height.
            // The two surfaces follow that table even during image loads,
            // label expansion or a change to the selected nutrition table.
            return Stack(
              children: [
                Positioned.fill(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _cardShell(0)),
                      const SizedBox(width: 12),
                      Expanded(child: _cardShell(1)),
                    ],
                  ),
                ),
                Material(
                  type: MaterialType.transparency,
                  child: Padding(
                    padding: inset,
                    child: Table(
                      columnWidths: {
                        1: FixedColumnWidth(12 + inset.horizontal),
                      },
                      children: [
                        for (var i = 0; i < rows.first.length; i++)
                          TableRow(
                            children: [
                              rows[0][i],
                              const SizedBox.shrink(),
                              rows[1][i],
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        if (both) ...[
          const SizedBox(height: 20),
          if (sourcePair)
            _sourcedPanel()
          else if (paired.isEmpty)
            const StatusNotice(
              title: 'No nutrition tables',
              message: 'No usable amounts were available. Check the packages for these values.',
            )
          else
            SectionCard(
              padding: MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Nutrition comparison',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Original table values',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  _comparisonSummary(),
                  const SizedBox(height: 12),
                  for (final row in paired) ...[
                    _comparisonRow(row),
                    if (row.name != paired.last.name) const Divider(height: 20),
                  ],
                  if (!_hasListing) ...[
                    const Divider(height: 24),
                    Text(
                      _products.any(
                            (p) =>
                                p!.report!.confirmedComparisonObservation ==
                                    null &&
                                !p.report!.isHistorical,
                          )
                          ? 'Review this label again for a sourced comparison. These values use the original amounts on this device.'
                          : 'A sourced comparison needs an exact public source and nutrition table for both products.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 16),
          _declarations(expanded: paired.isEmpty && !sourcePair),
          const SizedBox(height: 16),
          SectionCard(
            padding: 20,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FeatureIcon('shield'),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'A little context matters',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Sourced amounts use a common 100 g or 100 mL basis and the same preparation. Original values keep their printed basis. Unknown values stay unknown. Bars show relative amounts, not an overall health score.',
                      ),
                      if (_products.any(
                        (product) => product?.report?.isHistorical ?? false,
                      )) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Dated catalogue information may differ from the package you have.',
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          const SizedBox(height: 26),
          Text('Try a search', style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          ProductSearchIdeas(
            onSearch: (query) =>
                _choose(_products[0] == null ? 0 : 1, query: query),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                size: 20,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Check the flavour and pack size. Differences appear only when the label amounts can be compared.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _declarations({required bool expanded}) {
    final theme = Theme.of(context);
    Widget productColumn(int index) {
      final product = _products[index]!;
      final report = product.report;
      final listing = product.listing;
      final side = index == 0 ? 'A' : 'B';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$side · ${product.name}',
            style: theme.textTheme.titleMedium?.copyWith(color: _accent(side)),
          ),
          if (listing?.wrapperRows.isNotEmpty == true)
            const Text('Retailer recipe. Check your wrapper for changes.'),
          for (final (label, text) in [
            (
              'Ingredients',
              listing?.section('ingredients') ?? report?.ingredients.text,
            ),
            ('Contains', listing?.section('contains') ?? report?.contains.text),
            (
              'May contain',
              listing?.section('may_contain') ?? report?.mayContain.text,
            ),
          ]) ...[
            const SizedBox(height: 14),
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            Text(text ?? 'Unknown', style: theme.textTheme.bodySmall),
          ],
        ],
      );
    }

    return Card(
      child: ExpansionTile(
        initiallyExpanded: expanded,
        key: ValueKey((_products[0]!.id, _products[1]!.id)),
        shape: const Border(),
        title: Text(
          'Ingredients & allergens',
          style: theme.textTheme.titleMedium,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
        children: [
          LayoutBuilder(
            builder: (context, area) {
              if (area.maxWidth < 580 ||
                  MediaQuery.textScalerOf(context).scale(16) > 22) {
                return Column(
                  children: [
                    productColumn(0),
                    const Divider(height: 32),
                    productColumn(1),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: productColumn(0)),
                  const SizedBox(width: 28),
                  Expanded(child: productColumn(1)),
                ],
              );
            },
          ),
          const Divider(height: 28),
          Text(
            'Declarations may be incomplete or dated. Check the current pack for allergens.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _cardShell(int index, {Widget? child}) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final side = index == 0 ? 'A' : 'B';
    return Card(
      key: ValueKey('compare-product-$side'),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: _accent(side).withValues(alpha: .24)),
      ),
      color: theme.brightness == Brightness.dark
          ? colors.surfaceContainerLow
          : colors.surfaceContainerLowest,
      child: child,
    );
  }

  String? _photoUrl(ComparisonProduct? product) {
    final report = product?.report;
    return report == null
        ? product?.listing?.imageUrl
        : ReportImageDescriptor.fromReport(report)?.url;
  }

  // Keep the same six rows for an empty slot, a report and a listing.
  List<Widget> _cardRows(
    int index, {
    required bool compact,
    required bool stacked,
    required double contentWidth,
  }) {
    final product = _products[index];
    final report = product?.report;
    final listing = product?.listing;
    final alternative = _options[product];
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final side = index == 0 ? 'A' : 'B';
    final accent = _accent(side);
    final tables = _tables(index);
    final sources = _sourceOptions[index];
    final useSource =
        sources.isNotEmpty &&
        !_hasListing &&
        (_products[1 - index] == null || _source(1 - index) != null);
    final open = report != null && widget.onOpenReport != null
        ? () => widget.onOpenReport!(report)
        : listing != null && widget.onOpenListing != null
        ? () => widget.onOpenListing!(listing)
        : null;
    final imageUrl = _photoUrl(product);
    final narrow = compact && contentWidth < 128;
    final reservePhoto =
        imageUrl != null ||
        (!stacked && _photoUrl(_products[1 - index]) != null);
    final dimension = product == null
        ? (compact ? 52.0 : 72.0)
        : !reservePhoto
        ? (compact ? 72.0 : 104.0)
        : compact || stacked
        ? contentWidth.clamp(0.0, 248.0)
        : (contentWidth * .39).clamp(150.0, 210.0);
    final metadata = [
      if (product?.brand != null &&
          !product!.name.toLowerCase().startsWith(product.brand!.toLowerCase()))
        product.brand!,
      if ((report?.variant ?? listing?.variant) case final String variant)
        if (!product!.name.toLowerCase().contains(variant.toLowerCase()))
          variant,
      ?product?.quantity,
    ].join(' · ');
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          product?.name ?? 'Add a label',
          textAlign: product == null ? TextAlign.center : null,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: compact ? 16 : 20,
            fontWeight: FontWeight.w800,
            height: 1.28,
          ),
        ),
        if (product == null && _products[1 - index] != null) ...[
          const SizedBox(height: 8),
          Text(
            'Find by name or barcode',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
        if (metadata.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            metadata,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
    final image = report != null
        ? StoredProductPhoto(report: report, size: dimension, zoom: true)
        : listing != null && imageUrl != null
        ? ProductPhotoFrame(
            edge: dimension,
            name: listing.name,
            zoomUrl: imageUrl,
            child: Image.network(
              imageUrl,
              fit: BoxFit.contain,
              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              semanticLabel:
                  '${listing.name}. ${listing.imageAttribution}. ${listing.imageLicense}',
              errorBuilder: (_, _, _) => SizedBox.square(
                dimension: dimension,
                child: const Icon(Icons.inventory_2_outlined),
              ),
            ),
          )
        : SizedBox.square(
            dimension: dimension,
            child: Icon(
              product == null
                  ? Icons.add_circle_outline
                  : Icons.inventory_2_outlined,
              color: accent,
              size: compact ? 38 : 48,
            ),
          );
    final photo = SizedBox.square(
      dimension: dimension,
      child: Center(child: image),
    );
    return [
      Row(
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              side,
              style: TextStyle(
                color: theme.brightness == Brightness.dark
                    ? const Color(0xff10251e)
                    : Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (product != null)
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                  ),
                  onPressed: () => _choose(index),
                  child: Text('Change $side'),
                ),
              ),
            ),
        ],
      ),
      InkWell(
        key: ValueKey('compare-report-$side'),
        borderRadius: BorderRadius.circular(12),
        onTap: product == null ? () => _choose(index) : open,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: compact || product == null || stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: photo),
                    const SizedBox(height: 8),
                    identity,
                  ],
                )
              : Row(
                  children: [
                    photo,
                    const SizedBox(width: 14),
                    Expanded(child: identity),
                  ],
                ),
        ),
      ),
      if (product == null) ...[
        const SizedBox(height: 16),
        const SizedBox.shrink(),
        const SizedBox.shrink(),
      ] else ...[
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Divider(key: ValueKey('compare-divider-$side'), height: 22),
            Text(
              listing != null
                  ? listing.referencePack != null
                        ? 'Weight unconfirmed'
                        : _tableIds[index] == 'wrapper'
                        ? 'Partial wrapper'
                        : 'Website listing'
                  : report!.isHistorical
                  ? 'Catalogue facts'
                  : 'Current label',
              style: theme.textTheme.bodySmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (alternative != null) ...[
              Text(
                listing == null
                    ? 'Same barcode, different pack'
                    : 'Different barcode',
                style: theme.textTheme.bodySmall,
              ),
              TextButton(
                onPressed:
                    _products[1 - index]?.listing?.entryId ==
                        alternative.entryId
                    ? null
                    : () {
                        _setProduct(
                          index,
                          ComparisonProduct.listing(alternative),
                        );
                        _compare();
                      },
                child: Text(
                  'Use ${alternative.quantity} ${listing == null ? 'listing' : 'reference'}',
                ),
              ),
            ] else if (useSource ? sources.length <= 1 : tables.length <= 1)
              Text(
                (useSource
                        ? _source(index)?.basisLabel
                        : _table(index)?.label) ??
                    'Nutrition table unavailable',
                style: theme.textTheme.bodySmall,
              ),
            if (useSource && sources.length > 1) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey(
                  'source-$index:${product.id}:${_sourceIds[index]}',
                ),
                initialValue: _sourceIds[index],
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Source & table'),
                itemHeight: null,
                selectedItemBuilder: (_) => [
                  for (final source in sources)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        source.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                items: [
                  for (final source in sources)
                    DropdownMenuItem(
                      value: source.id,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(source.label),
                      ),
                    ),
                ],
                onChanged: (value) {
                  setState(() => _sourceIds[index] = value);
                  _compare();
                },
              ),
            ] else if (!useSource && tables.length > 1) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey('$index:${product.id}:${_tableIds[index]}'),
                initialValue: _tableIds[index],
                iconSize: narrow ? 18 : 24,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Table for $side',
                  contentPadding: compact
                      ? EdgeInsets.symmetric(
                          horizontal: narrow ? 6 : 10,
                          vertical: 14,
                        )
                      : null,
                ),
                itemHeight: null,
                selectedItemBuilder:
                    compact &&
                        tables.map((t) => t.shortLabel).toSet().length ==
                            tables.length
                    ? (_) => [
                        for (final table in tables)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              table.shortLabel,
                              semanticsLabel: table.label,
                              style: narrow
                                  ? theme.textTheme.bodySmall
                                  : theme.textTheme.bodyMedium,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ]
                    : null,
                items: [
                  for (final table in tables)
                    DropdownMenuItem(
                      value: table.id,
                      child: Text(
                        table.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _tableIds[index] = value),
              ),
            ],
          ],
        ),
        Theme(
          data: theme.copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 8),
            title: Text('Label details', style: theme.textTheme.bodySmall),
            children: [
              if (report != null) ...[
                Text(report.basisLabel, style: theme.textTheme.bodySmall),
                if (useSource)
                  Text(_source(index)!.label, style: theme.textTheme.bodySmall),
                for (final source in report.sourceLabels)
                  Text(source, style: theme.textTheme.bodySmall),
              ] else if (listing != null) ...[
                Text(
                  '${listing.provider} · ${listing.retrievedAt.split('T').first}',
                ),
                SelectableText(
                  listing.sourceUrl,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ],
      if (product == null)
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: theme.brightness == Brightness.dark
                ? const Color(0xff10251e)
                : Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          ),
          onPressed: () => _choose(index),
          child: Text('Choose $side'),
        )
      else if (open != null)
        TextButton(
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          onPressed: open,
          child: Text('Open report $side'),
        )
      else
        const SizedBox.shrink(),
    ];
  }

  Color _accent(String side) {
    final theme = Theme.of(context);
    if (side == 'A') return theme.colorScheme.primary;
    return theme.brightness == Brightness.dark
        ? const Color(0xffa8cafd)
        : const Color(0xff345a86);
  }

  Widget _comparisonSummary() {
    final theme = Theme.of(context);
    final left = _table(0);
    final right = _table(1);
    final compatible =
        left != null && right != null && left.compatibleWith(right);
    final hasWrapper = _tableIds.contains('wrapper');
    final title = hasWrapper
        ? 'Partial wrapper values'
        : _hasListing
        ? 'Dated website information'
        : left == null || right == null
        ? 'More label information needed'
        : compatible
        ? 'Matching label amounts'
        : 'Different label amounts';
    final body = hasWrapper
        ? 'Only the visible figures are shown. Choose Retailer for its separate recipe and ingredient list.'
        : _hasListing
        ? 'Check the pack and table basis. Website values are shown as listed, without calculated differences.'
        : compatible
        ? left.label
        : 'Choose matching amounts and preparation to compare.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        Text(body, style: theme.textTheme.bodySmall),
      ],
    );
  }

  Widget _sourcedPanel() {
    final result = _sourced;
    return SectionCard(
      key: const Key('sourced-comparison'),
      padding: MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Sourced comparison',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          if (_comparing) const BusyNotice('Comparing sourced amounts…'),
          if (_comparisonError != null) ...[
            Text(_comparisonError!),
            TextButton.icon(
              onPressed: _compare,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry sourced comparison'),
            ),
          ],
          if (result != null) ...[
            Text(
              result.status == 'not_comparable'
                  ? 'These tables cannot be compared'
                  : result.basisLabel,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Numeric differences describe amounts only; they do not select a healthier product.',
            ),
            const SizedBox(height: 12),
            for (final row in result.rows) ...[
              _comparisonRow(
                NutritionComparison(
                  name: row.name,
                  left: ComparisonValue(row.a.value, row.a.unit),
                  right: ComparisonValue(row.b.value, row.b.unit),
                  compatible: row.difference != null,
                  sourcedDifference: row.difference,
                  sourcedSummary: row.difference == null
                      ? comparisonReason(
                          row.reason ?? row.a.reason ?? row.b.reason,
                        )
                      : null,
                ),
              ),
              if (row.name != result.rows.last.name) const Divider(height: 24),
            ],
            ExpansionTile(
              title: const Text('Original rows & source references'),
              tilePadding: EdgeInsets.zero,
              children: [
                for (final pair in [('A', result.a), ('B', result.b)])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('${pair.$1} · ${pair.$2.sourceLabel}'),
                        const SizedBox(height: 8),
                        for (final value in pair.$2.originalRows)
                          Text(
                            '${(value as JsonMap)['nutrient'].toString().replaceAll('_', ' ')}: ${value['value'] == null ? 'Unknown' : '${formatNumber((value['value'] as num).toDouble())} ${value['unit']}'} · ${basisDescription(value['basis'], value['preparation'])}',
                          ),
                        const SizedBox(height: 8),
                        SelectableText('Table: ${pair.$2.tableId}'),
                        if (pair.$2.raw['requested_reference'] != null)
                          SelectableText(
                            'Source reference: ${pair.$2.raw['requested_reference']}',
                          ),
                        for (final warning in (pair.$2.raw['warnings'] as List))
                          Text(comparisonReason(warning as String)),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _comparisonRow(NutritionComparison row) {
    final theme = Theme.of(context);
    const labels = {
      'sugars': 'Total sugars',
      'sugar_unspecified': 'Sugar (type unspecified)',
      'trans_fat': 'Trans fat',
      'cholesterol': 'Cholesterol',
      'calcium': 'Calcium',
      'iron': 'Iron',
      'added_sugars': 'Added sugar',
      'fibre': 'Fibre',
      'protein': 'Protein',
      'sodium': 'Sodium',
      'energy': 'Energy',
      'fat': 'Total fat',
      'saturated_fat': 'Saturated fat',
      'carbohydrates': 'Carbohydrates',
      'carbohydrates_total': 'Total carbohydrates',
      'salt': 'Salt',
    };
    final maximum = [
      row.left.value ?? 0,
      row.right.value ?? 0,
    ].fold<double>(0, (a, b) => a > b ? a : b);
    final heading = Row(
      children: [
        Icon(
          switch (row.name) {
            'sugars' || 'added_sugars' => Icons.view_in_ar_outlined,
            'energy' => Icons.local_fire_department_outlined,
            'protein' => Icons.fitness_center_outlined,
            'fat' ||
            'saturated_fat' ||
            'trans_fat' => Icons.water_drop_outlined,
            'fibre' ||
            'carbohydrates' ||
            'carbohydrates_total' => Icons.grass_outlined,
            _ => Icons.scatter_plot_outlined,
          },
          size: 19,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            labels[row.name] ?? row.name.replaceAll('_', ' '),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
    final stackAmounts = MediaQuery.textScalerOf(context).scale(16) > 22;
    final amounts = stackAmounts
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _amount('A', row.left, row.difference != null, maximum),
              const SizedBox(height: 12),
              _amount('B', row.right, row.difference != null, maximum),
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _amount('A', row.left, row.difference != null, maximum),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: _amount('B', row.right, row.difference != null, maximum),
              ),
            ],
          );
    return Semantics(
      container: true,
      child: Padding(
        key: ValueKey('compare-nutrient-${row.name}'),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide =
                constraints.maxWidth >= 600 &&
                MediaQuery.textScalerOf(context).scale(16) <= 22;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(width: 200, child: heading),
                      const SizedBox(width: 20),
                      Expanded(child: amounts),
                    ],
                  )
                else ...[
                  heading,
                  const SizedBox(height: 12),
                  amounts,
                ],
                if (!_hasListing) const SizedBox(height: 6),
                if (!_hasListing)
                  Padding(
                    padding: EdgeInsets.only(left: wide ? 220 : 0),
                    child: Text(
                      row.summary,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _amount(
    String side,
    ComparisonValue value,
    bool compatible,
    double maximum,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '$side · ${value.label}',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: _accent(side),
          fontFeatures: const [FontFeature.tabularFigures()],
          fontWeight: FontWeight.w700,
        ),
      ),
      if (compatible && value.value != null) ...[
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              minHeight: 9,
              value: maximum == 0 ? 0 : value.value! / maximum,
              color: _accent(side),
              backgroundColor: Theme.of(context)
                  .colorScheme
                  .surfaceContainerHighest,
            ),
          ),
        ),
      ],
    ],
  );
}

class _CompareIntro extends StatelessWidget {
  const _CompareIntro();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, area) {
      final theme = Theme.of(context);
      final compact = area.maxWidth < 560;
      final large = MediaQuery.textScalerOf(context).scale(16) > 20;
      final art = DepthArtwork(
        scene: ArtworkScene.compare,
        child: Image.asset(
          'assets/artwork/compare-packets.webp',
          width: compact
              ? area.maxWidth * .38
              : (area.maxWidth * .36).clamp(180, 320),
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
      );
      final title = Text(
        'Compare products',
        style: theme.textTheme.headlineLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: compact ? 26 : 36,
          height: 1.12,
          letterSpacing: -.7,
        ),
      );
      final description = Text(
        'Search by name, brand or barcode, or choose from your library.',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: const Color(0xffdef4e9),
          height: 1.45,
          fontSize: compact ? 14 : 17,
        ),
      );
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff0c4239), Color(0xff16604e), Color(0xff287663)],
          ),
        ),
        child: Padding(
          padding: compact
              ? const EdgeInsets.fromLTRB(20, 18, 14, 20)
              : const EdgeInsets.fromLTRB(32, 24, 24, 24),
          child: compact || large
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (large)
                      title
                    else
                      Row(
                        children: [
                          Expanded(child: title),
                          art,
                        ],
                      ),
                    const SizedBox(height: 12),
                    description,
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          title,
                          const SizedBox(height: 14),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 400),
                            child: description,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    art,
                  ],
                ),
        ),
      );
    },
  );
}
