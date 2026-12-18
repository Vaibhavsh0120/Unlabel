part of 'product_info_page.dart';

class _ResearchContent extends StatelessWidget with _ListingText {
  const _ResearchContent({
    required this.product,
    this.reference,
    this.repository,
    this.frontClaims = const [],
  });
  @override
  final ResearchedProduct product;
  final Future<ResearchedProduct?>? reference;
  final UnlabelRepository? repository;
  final List<String> frontClaims;

  @override
  Widget build(BuildContext context) {
    if (reference == null) return _results(context, null);
    return FutureBuilder<ResearchedProduct?>(
      key: ValueKey(product.entryId),
      future: reference,
      builder: (context, snapshot) => _results(
        context,
        snapshot.data,
        loading: snapshot.connectionState == ConnectionState.waiting,
      ),
    );
  }

  Widget _results(
    BuildContext context,
    ResearchedProduct? other, {
    bool loading = false,
  }) {
    final theme = Theme.of(context);
    final wrapper = product.wrapperRows;
    final referenceSize = product.referencePack?.quantity;
    final conflicts = product.metadata['conflicts'];
    final hasConflict =
        product.conflictFields.isNotEmpty ||
        (conflicts is List && conflicts.isNotEmpty);
    return ProductResultsLayout(
      main: [
        ResultsIdentityCard(
          comparison: ComparisonProduct.listing(product),
          name: product.name,
          brand: product.brand,
          variant: product.variant,
          quantity: referenceSize == null
              ? product.quantity
              : '${product.quantity} · $referenceSize pack pictured',
          barcode: product.barcode,
          imageUrl: product.imageUrl,
          imageDescription:
              '${product.imageAttribution ?? ''}. ${product.imageLicense ?? ''}',
        ),
        const SizedBox(height: 16),
        if (referenceSize == null)
          _SourceSummary(product: product)
        else
          ResultsSummaryCard(
            count: product.packStatements.length,
            heading: 'Pack wording',
            message: product.packStatements.join(' · '),
            qualification: 'Check the net weight and panel on your pouch.',
          ),
        const StudioSectionTitle(StudioSection.sources, 'Evidence at a glance'),
        ResultsFactsGrid(
          children: [
            ResultsFact(
              icon: 'document-text',
              title: 'Ingredient declaration',
              detail: other != null
                  ? 'Separate ${other.quantity} label'
                  : product.section('ingredients') == null
                  ? 'Not declared in this source'
                  : 'Original wording available.',
              status: other != null
                  ? 'Reference'
                  : product.section('ingredients') == null
                  ? 'Unknown'
                  : 'Recorded',
              uncertain: product.section('ingredients') == null,
            ),
            ResultsFact(
              icon: 'fire',
              title: 'Nutrition tables',
              detail: other != null
                  ? 'Separate ${other.quantity} label'
                  : switch (product.tables.length) {
                      0 => 'Check the panel on your pack.',
                      1 => 'One table with its original serving basis.',
                      _ =>
                        '${product.tables.length} tables with separate serving bases.',
                    },
              status: other != null
                  ? 'Reference'
                  : product.tables.isEmpty
                  ? 'Unavailable'
                  : 'Source attached',
              uncertain: product.tables.isEmpty,
            ),
            const ResultsFact(
              icon: 'shield',
              title: 'Claim evidence',
              detail: 'Website facts do not confirm current front claims.',
              status: 'Not assessed',
              uncertain: true,
            ),
            ResultsFact(
              icon: 'history',
              title: 'Package context',
              detail: 'Check the size and variant.',
              status: product.match == 'exact_sku'
                  ? 'Dated listing'
                  : 'Check product identity',
              uncertain: true,
            ),
          ],
        ),
        if (product.packStatements.isNotEmpty) ...[
          const StudioSectionTitle(StudioSection.claims, 'On the pack'),
          _PackStatements(product: product),
        ],
        if (wrapper.isNotEmpty) ...[
          const StudioSectionTitle(
            StudioSection.nutrition,
            'Printed on the wrapper',
          ),
          ResultsSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NutritionChart(rows: wrapper, basis: 'Per 100 g'),
                const SizedBox(height: 10),
                Text(
                  'Partial wrapper · retailer values differ.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
        if (product.tables.isNotEmpty) ...[
          StudioSectionTitle(
            StudioSection.nutrition,
            wrapper.isEmpty
                ? 'Nutrition snapshot'
                : 'Retailer nutrition · ${product.quantity}',
          ),
          ResultsSurface(
            child: NutritionChart(
              showCubes: product.conflictFields.isEmpty && !hasConflict,
              rows: (product.tables.first['rows'] as List)
                  .map((row) => Map<String, dynamic>.from(row as Map))
                  .toList(),
              basis: basisDescription(
                product.tables.first['basis'],
                product.tables.first['preparation'],
              ),
            ),
          ),
          if (product.metadata['pack_family'] is String) ...[
            const SizedBox(height: 12),
            _PackOptions(product: product, repository: repository),
          ],
          const StudioSectionTitle(
            StudioSection.nutrition,
            'Full nutrition tables',
          ),
        ] else
          StudioSectionTitle(
            StudioSection.nutrition,
            referenceSize == null
                ? 'Nutrition'
                : 'Nutrition · $referenceSize reference',
          ),
        if (loading)
          const LinearProgressIndicator()
        else if (referenceSize != null && other == null)
          const Text(
            'Reference unavailable. Check the label or try another pack size.',
          ),
        if (other != null) ...[
          ResultsSurface(
            child: NutritionChart(
              rows: (other.tables.first['rows'] as List).cast<JsonMap>(),
              basis: basisDescription(
                other.tables.first['basis'],
                other.tables.first['preparation'],
              ),
            ),
          ),
          const SizedBox(height: 10),
          _ReferenceHeading(other),
        ],
        if (product.tables.isEmpty && product.metadata['pack_family'] is String)
          _PackOptions(product: product, repository: repository)
        else
          SectionCard(
            padding: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (product.tables.isEmpty)
                  const Text(
                    'This source has no usable nutrition table. Check the pack for amounts.',
                  ),
                for (final table in product.tables)
                  ExpansionTile(
                    initiallyExpanded:
                        product.tables.length == 1 &&
                        (table['rows'] as List).length <= 5,
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: 10),
                    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                    title: Text(
                      basisDescription(table['basis'], table['preparation']),
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text(switch (table['source']) {
                      'retailer_transcription' => 'Retailer table',
                      'packaging' => 'Recorded package table',
                      _ => 'Manufacturer declaration',
                    }, style: theme.textTheme.bodySmall),
                    children: [
                      if (table['basis']['description']
                          case final String details?)
                        Text(details),
                      for (final row in table['rows'] as List) ...[
                        const Divider(height: 1),
                        _nutrient(row as JsonMap),
                      ],
                      const SizedBox(height: 10),
                      _provenance(table['provenance'] as JsonMap, theme),
                    ],
                  ),
              ],
            ),
          ),
      ],
      aside: [
        if (repository != null && product.barcode != null)
          _CatalogueClaims(
            repository: repository!,
            barcode: product.barcode!,
            claims: frontClaims,
          ),
        if (repository != null && product.barcode != null)
          _ProductSupplements(
            repository: repository!,
            barcode: product.barcode!,
          ),
        SectionCard(
          padding: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${researchProviderLabel(product.provider)} · collected ${_day(product.retrievedAt)}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Text(switch (product.match) {
                'exact_sku' => 'Dated information. Check your current package.',
                'brand_family_only' =>
                  'Variant information. Barcode unconfirmed.',
                _ => 'Package unconfirmed. Check the variant and size.',
              }),
              if (hasConflict) ...[
                const SizedBox(height: 12),
                const Text('Sources disagree. Read the source notes.'),
              ],
              for (final warning in product.warnings.map(_warning).toSet()) ...[
                const SizedBox(height: 8),
                Text(warning),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        StudioSectionTitle(
          StudioSection.ingredients,
          referenceSize != null
              ? 'Ingredients · $referenceSize reference'
              : wrapper.isEmpty
              ? 'Ingredients & allergens'
              : 'Retailer ingredients',
        ),
        if (other != null) _ReferenceHeading(other),
        if (loading)
          const LinearProgressIndicator()
        else
          _SourceDeclarations(product: other ?? product),
        const StudioSectionTitle(StudioSection.sources, 'Source'),
        _selectable(
          product.sourceUrl,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.primary,
            height: 1.5,
          ),
        ),
        TextButton.icon(
          onPressed: () async {
            try {
              await Clipboard.setData(ClipboardData(text: product.sourceUrl));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Source link copied')),
                );
              }
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Could not copy the link. You can select it above.',
                    ),
                  ),
                );
              }
            }
          },
          icon: const Icon(Icons.copy_outlined),
          label: const Text('Copy source link'),
        ),
        Text(
          product.sourceUpdatedAt == null
              ? 'No product update date provided.'
              : 'Source updated ${_day(product.sourceUpdatedAt!)}',
        ),
        Text(
          product.barcode == null
              ? 'Barcode unknown'
              : 'Barcode ${product.barcode}',
        ),
        if (product.metadata.isNotEmpty ||
            product.conflictFields.isNotEmpty) ...[
          const SizedBox(height: 20),
          ExpansionTile(
            title: const Text('Source notes and missing information'),
            children: [
              if (product.conflictFields.isNotEmpty)
                _note(
                  'Fields where sources disagree',
                  product.conflictFields.map(_field).join('\n'),
                  theme,
                ),
              for (final entry in product.metadata.entries)
                if (entry.key == 'candidate_numeric_table')
                  _candidateTable(entry.value, theme)
                else if (entry.key == 'candidate_numeric_table_alternatives' &&
                    entry.value is List)
                  for (final table in entry.value as List)
                    _candidateTable(table, theme, alternative: true)
                else
                  _note(_label(entry.key), _describe(entry.value), theme),
            ],
          ),
        ],
      ],
    );
  }

  Widget _candidateTable(
    Object? value,
    ThemeData theme, {
    bool alternative = false,
  }) {
    if (value is! JsonMap || value['rows'] is! List) {
      return _note('Reported website nutrition', _describe(value), theme);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            alternative
                ? 'Alternative website values'
                : 'Reported website values',
            style: theme.textTheme.titleSmall,
          ),
          const Text('Unconfirmed website values. Check your package.'),
          Text(basisDescription(value['basis'], value['preparation'])),
          if (value['source_url'] is String)
            _selectable(value['source_url'] as String),
          if (value['retrieved_at'] is String)
            Text('Collected ${value['retrieved_at']}'),
          for (final row in value['rows'] as List)
            if (row is JsonMap) _nutrient(row, candidate: true),
          for (final entry in value.entries)
            if (!const [
              'rows',
              'basis',
              'preparation',
              'source_url',
              'retrieved_at',
            ].contains(entry.key))
              Text('${_label(entry.key)}: ${_describe(entry.value)}'),
        ],
      ),
    );
  }

  Widget _nutrient(JsonMap row, {bool candidate = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: Text(
            '${row['raw_label'] ?? row['nutrient'] ?? 'Nutrient unknown'}'
                .replaceAll('_', ' '),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: Text(
            _value(row, candidate: candidate),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    ),
  );

  Widget _note(String title, String text, ThemeData theme) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        _selectable(text.isEmpty ? 'Unknown' : text),
      ],
    ),
  );

  String _warning(String code) => switch (code) {
    'researched_web_facts_not_current_package_confirmation' =>
      'Website facts do not confirm your current package.',
    'allergen_safety_not_assessed' => 'Allergen safety has not been assessed.',
    _ => 'Some source information is unavailable.',
  };
  String _value(JsonMap row, {bool candidate = false}) {
    if (row['value'] == null || row['qualifier'] == 'unknown') return 'Unknown';
    final prefix = switch (row['qualifier']) {
      'less_than' => 'Less than ',
      'less_than_or_equal' => 'At most ',
      'greater_than' => 'More than ',
      'greater_than_or_equal' => 'At least ',
      'approximate' => 'About ',
      null when !candidate => 'Unknown ',
      _ => '',
    };
    return '$prefix${row['value']} ${row['unit'] ?? ''}'.trim();
  }

  String _field(String key) => key
      .replaceAll('candidate_numeric_table.', 'reported nutrition: ')
      .replaceAll('sections.', '')
      .replaceAll('_', ' ');
  String _label(String key) => switch (key) {
    'front_claims' => 'Pack wording',
    'quantity_variants' => 'Other recorded sizes',
    'pack_family' => 'Product family',
    'pack_notice' => 'Check the wrapper',
    'conflicts' => 'Source disagreements',
    'unknowns' => 'Missing information',
    'notes' => 'Notes',
    'identity_note' => 'Package identity',
    'evidence' => 'Source evidence',
    'candidate_numeric_table' => 'Retailer nutrition record',
    'candidate_numeric_table_alternatives' =>
      'Alternative retailer nutrition records',
    'field' => 'Field',
    'status' => 'Status',
    'alternatives' => 'Reported alternatives',
    'resolution' => 'How this is handled',
    'source' => 'Source',
    'source_url' => 'Source link',
    'retrieved_at' => 'Collected',
    'source_updated_at' => 'Updated',
    'raw_label' => 'Label wording',
    _ => _field(key),
  };
  String _describe(Object? value) => value is List
      ? value.map(_describe).where((item) => item.isNotEmpty).join('\n\n')
      : value is Map
      ? value.entries
            .map(
              (item) =>
                  '${_label(item.key.toString())}: ${_describe(item.value)}',
            )
            .join('\n')
      : value == null
      ? 'Unknown'
      : switch (value) {
          'unconfirmed_retailer_candidate_not_runtime_nutrition' =>
            'Unconfirmed; check your package.',
          'retailer_attributes' => 'Retailer product details',
          'retailer_nutrition_information' => 'Retailer nutrition summary',
          _ => value.toString().replaceAll('_', ' '),
        };
}

mixin _ListingText {
  ResearchedProduct get product;
  String _day(String value) => value.substring(0, 10);
  Widget _selectable(String text, {TextStyle? style}) =>
      ResultsSelectableText(text, style: style);
  Widget _provenance(JsonMap source, ThemeData theme) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${researchProviderLabel(source['provider'] as String)} · collected ${_day(source['retrieved_at'] as String)}',
          style: theme.textTheme.bodySmall,
        ),
        if (source['source_updated_at'] != null)
          Text(
            'Source updated ${_day(source['source_updated_at'] as String)}',
            style: theme.textTheme.bodySmall,
          ),
        if (source['url'] != product.sourceUrl)
          _selectable(
            source['url'] as String,
            style: theme.textTheme.bodySmall,
          ),
      ],
    ),
  );
}

class _ReferenceHeading extends StatelessWidget {
  const _ReferenceHeading(this.pack);
  final ResearchedProduct pack;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      'Different barcode · ${pack.barcode}. Check your pouch.',
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}

class _SourceSummary extends StatelessWidget {
  const _SourceSummary({required this.product, super.key});
  final ResearchedProduct product;
  @override
  Widget build(BuildContext context) => ResultsSummaryCard(
    count: product.tables.fold<int>(
      [
        'ingredients',
        'contains',
        'may_contain',
      ].where((field) => product.section(field) != null).length,
      (count, table) =>
          count +
          (table['rows'] as List)
              .where(
                (row) =>
                    row is JsonMap &&
                    row['value'] != null &&
                    row['qualifier'] != 'unknown',
              )
              .length,
    ),
    heading: 'Sourced product information',
    message:
        '${researchProviderLabel(product.provider)} · ${product.retrievedAt.substring(0, 10)}',
    qualification: 'Check your package. No health score is assigned.',
  );
}

class _SourceDeclarations extends StatelessWidget with _ListingText {
  const _SourceDeclarations({required this.product});
  @override
  final ResearchedProduct product;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResultsAllergenNotice(
          contains: product.section('contains'),
          mayContain: product.section('may_contain'),
        ),
        const SizedBox(height: 12),
        ResultsSurface(
          padding: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (product.section('ingredients') case final text?)
                IngredientGuide(text)
              else
                const Text('No ingredient list in this source.'),
              if (product.sectionInfo('ingredients') case final info?) ...[
                const SizedBox(height: 8),
                Text(switch (info['completeness']) {
                  'partial' => 'Partial declaration',
                  'unknown' => 'Declaration completeness unknown',
                  _ => 'Complete declaration',
                }, style: theme.textTheme.bodySmall),
                _provenance(info['provenance'] as JsonMap, theme),
              ],
              if (product.section('contains') == null &&
                  product.section('may_contain') == null)
                for (final title in ['Contains', 'May contain']) ...[
                  const Divider(height: 20),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      Text(title, style: theme.textTheme.titleSmall),
                      Text(
                        'Not declared in this source',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ]
              else
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    'Allergen sources',
                    style: theme.textTheme.titleSmall,
                  ),
                  expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final key in ['contains', 'may_contain']) ...[
                      Text(
                        key == 'contains' ? 'Contains' : 'May contain',
                        style: theme.textTheme.titleSmall,
                      ),
                      if (product.sectionInfo(key) case final info?) ...[
                        Text(
                          info['completeness'] == 'partial'
                              ? 'Partial declaration'
                              : info['completeness'] == 'complete'
                              ? 'Complete declaration'
                              : 'Declaration completeness unknown',
                          style: theme.textTheme.bodySmall,
                        ),
                        _provenance(info['provenance'] as JsonMap, theme),
                      ] else
                        const Text('Not declared in this source'),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PackStatements extends StatelessWidget {
  const _PackStatements({required this.product});
  final ResearchedProduct product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ResultsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Pack wording · ${product.retrievedAt.substring(0, 10)}',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          for (final statement in product.packStatements)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.sell_outlined,
                    size: 19,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      statement,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 24),
          Text(
            'The source shows these statements for this pack. Check your wrapper for changes. Claims have not been independently verified.',
            style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}
