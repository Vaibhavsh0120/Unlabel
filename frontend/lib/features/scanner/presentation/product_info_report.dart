part of 'product_info_page.dart';

class _ReportContent extends StatefulWidget {
  const _ReportContent({
    required this.report,
    required this.store,
    required this.onChanged,
    this.sessionPhoto,
    this.repository,
    this.frontClaims = const [],
    super.key,
  });

  final ProductReport report;
  final LocalStore store;
  final VoidCallback onChanged;
  // Never serialized into history, saved products or account synchronization.
  final Uint8List? sessionPhoto;
  final UnlabelRepository? repository;
  final List<String> frontClaims;

  @override
  State<_ReportContent> createState() => _ReportContentState();
}

class _ReportContentState extends State<_ReportContent> {
  bool _saved = false;
  bool _saving = false;
  bool _checkingSaved = true;
  String? _savedError;
  ResearchedProduct? _otherSource;
  ResearchedProduct? _reviewPack;

  @override
  void initState() {
    super.initState();
    _readSaved();
    unawaited(_findListing());
  }

  // Historical reports can lack both declarations and usable amounts. Keep the
  // exact barcode listing separate from the saved report, including its date.
  Future<void> _findListing() async {
    final match = await widget.repository?.historicalListing(widget.report);
    if (!mounted || match == null) return;
    setState(() {
      if (match.automatic) {
        _otherSource = match.product;
      } else {
        _reviewPack = match.product;
      }
    });
  }

  Widget _listingCard(ResearchedProduct listing) {
    final navigation = AppShellScope.maybeOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SectionCard(
        padding: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Another source for this barcode',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text([listing.name, ?listing.quantity].join(' · ')),
            const SizedBox(height: 4),
            Text(
              '${researchProviderLabel(listing.provider)} · ${listing.retrievedAt.substring(0, 10)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              icon: const Icon(Icons.article_outlined),
              label: const Text('View sourced details'),
              onPressed: () => Navigator.of(context).push<void>(
                ShellContentRoute<void>(
                  context: context,
                  builder: (_) => ProductInfoPage.research(
                    product: listing,
                    navigation: navigation,
                    repository: widget.repository,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _readSaved() async {
    setState(() {
      _checkingSaved = true;
      _savedError = null;
    });
    try {
      final items = await widget.store.saved();
      if (mounted) {
        setState(
          () => _saved = items.any((item) => item.id == widget.report.id),
        );
      }
    } on AppFailure catch (error) {
      if (mounted) {
        setState(() => _savedError = error.userMessage);
      }
    } finally {
      if (mounted) setState(() => _checkingSaved = false);
    }
  }

  Future<void> _toggleSaved() async {
    if (_saving || _checkingSaved || _savedError != null) return;
    setState(() => _saving = true);
    try {
      if (_saved) {
        await widget.store.removeSaved(widget.report.id);
      } else {
        await widget.store.save(widget.report);
      }
      if (!mounted) return;
      setState(() => _saved = !_saved);
      if (_saved) {
        unawaited(NotificationScope.maybeOf(context)?.reportSaved());
      }
      unawaited(UiFeedback.confirmed());
      widget.onChanged();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _saved ? 'Saved on this device' : 'Removed from saved products',
          ),
        ),
      );
    } on AppFailure catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.userMessage)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _saveAction() => OutlinedButton.icon(
    key: const Key('save-report'),
    style: OutlinedButton.styleFrom(
      foregroundColor: Theme.of(context).colorScheme.primary,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      side: BorderSide(color: Theme.of(context).colorScheme.primary),
    ),
    onPressed: _saving || _checkingSaved || _savedError != null
        ? null
        : _toggleSaved,
    icon: _saving || _checkingSaved
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(_saved ? Icons.bookmark : Icons.bookmark_outline),
    label: Text(
      _checkingSaved
          ? 'Checking saved status…'
          : _saving
          ? 'Saving…'
          : _saved
          ? (MediaQuery.sizeOf(context).width < 600
                ? 'Saved'
                : 'Saved · remove')
          : (MediaQuery.sizeOf(context).width < 600
                ? 'Save'
                : 'Save on this device'),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final theme = Theme.of(context);
    final photo = ReportImageDescriptor.fromReport(report);
    final listing = _otherSource;
    final wrapper = _reviewPack?.wrapperRows ?? const <JsonMap>[];
    final printed = wrapper.isEmpty ? null : _reviewPack;
    final showReferenceIngredients =
        printed != null &&
        printed.section('ingredients') != null &&
        [report.ingredients, report.contains, report.mayContain].every(
          (field) =>
              field.text == null &&
              !const ['conflict', 'not_comparable'].contains(field.status),
        );
    final sourcedTable = report.nutrients.isEmpty && listing != null
        ? listing.tables.firstOrNull
        : null;
    final showDeclarations =
        listing != null &&
        report.ingredients.text == null &&
        report.contains.text == null &&
        report.mayContain.text == null &&
        listing.section('ingredients') != null &&
        [report.ingredients, report.contains, report.mayContain].every(
          (s) => !const ['conflict', 'not_comparable'].contains(s.status),
        );
    final identity = ResultsIdentityCard(
      comparison: sourcedTable != null && listing != null
          ? ComparisonProduct.listing(listing)
          : ComparisonProduct.report(report),
      key: const Key('report-product-card'),
      name: printed?.metadata['pack_family'] as String? ?? report.name,
      brand: report.brand,
      variant: report.variant,
      quantity: wrapper.isNotEmpty && report.quantity != null
          ? '${report.quantity} · earlier catalogue'
          : report.quantity ??
                (listing?.quantity == null
                    ? null
                    : "${listing!.quantity} · dated listing"),
      photo: widget.sessionPhoto,
      imageUrl: printed?.imageUrl ?? photo?.url ?? listing?.imageUrl,
      imageDescription: printed?.imageUrl != null
          ? printed?.imageAttribution
          : photo == null
          ? listing?.imageAttribution
          : '${photo.attribution}. ${photo.license}.',
      barcode: report.barcode,
      actions: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _saveAction(),
          if (_savedError != null) ...[
            const SizedBox(height: 8),
            Text('Saved status could not be loaded. $_savedError'),
            TextButton(
              onPressed: _readSaved,
              child: const Text('Retry saved status'),
            ),
          ],
        ],
      ),
    );
    final nutrition = sourcedTable != null && listing != null
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${researchProviderLabel(listing.provider)} · ${listing.retrievedAt.substring(0, 10)}',
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              const Text(
                'This dated table matches the barcode. The original catalogue report has no nutrition values.',
              ),
              const SizedBox(height: 12),
              ResultsSurface(
                child: NutritionChart(
                  rows: (sourcedTable['rows'] as List).cast<JsonMap>(),
                  basis: basisDescription(
                    sourcedTable['basis'],
                    sourcedTable['preparation'],
                  ),
                ),
              ),
            ],
          )
        : report.nutrients.isEmpty
        ? const StatusNotice(
            title: 'Nutrition is not available',
            message: 'No usable printed nutrient rows were found. Check the nutrition table on your package.',
          )
        : _NutritionSnapshot(nutrients: report.nutrients);
    final claims = SectionCard(
      padding: 16,
      child: report.claims.isEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report.isHistorical
                      ? 'Current claims need the current label'
                      : 'No front claims captured',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  report.isHistorical
                      ? 'Catalogue nutrient values cannot establish claims on a current package.'
                      : 'Photograph the front and back labels to check printed claims.',
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < report.claims.length; index++) ...[
                  _ClaimRow(report.claims[index]),
                  if (index < report.claims.length - 1) const Divider(),
                ],
              ],
            ),
    );
    final ingredients = _ReportDeclarations(report: report);
    final allergen = ResultsAllergenNotice(
      contains: report.contains.text,
      mayContain: report.mayContain.text,
    );
    final unknown = _UnknownFacts(
      items: {...report.missingInputs, ...report.warnings}.map(_human).toList(),
    );
    final sources = ResultsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (report.sourceLabels.isEmpty)
            const Text('Source details are unavailable in this report.')
          else
            for (final source in report.sourceLabels)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ResultsSelectableText(source),
              ),
          if (photo != null) ...[
            ResultsSelectableText(
              '${photo.attribution} · Creative Commons Attribution-ShareAlike 3.0 (${photo.license})',
            ),
            ResultsSelectableText(photo.licenseUrl),
            const SizedBox(height: 12),
          ],
          if (printed != null) ...[
            Text('Retailer reference · ${printed.quantity}'),
            ResultsSelectableText(printed.sourceUrl),
            if (printed.metadata['evidence'] case {
              'wrapper_url': final String url,
            })
              ResultsSelectableText(url),
            const SizedBox(height: 12),
          ],
          const Text(
            'These explanations describe the supplied label facts. They do not establish a health score, allergy safety or regulatory compliance.',
          ),
        ],
      ),
    );
    final core = <Widget>[
      identity,
      const SizedBox(height: 16),
      if ((sourcedTable != null || showDeclarations) && listing != null)
        _SourceSummary(
          product: listing,
          key: const Key('report-evidence-summary'),
        )
      else
        _ReportSummary(report: report),
      const StudioSectionTitle(StudioSection.sources, 'Evidence at a glance'),
      _EvidenceOverview(
        report: report,
        listing: listing,
        showDeclarations: showDeclarations,
      ),
      StudioSectionTitle(
        StudioSection.nutrition,
        wrapper.isEmpty ? 'Nutrition snapshot' : 'Printed on the wrapper',
      ),
      if (_reviewPack case final pack?) ...[
        if (wrapper.isNotEmpty) ...[
          Text(
            pack.packStatements.join(' · '),
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 10),
          ResultsSurface(
            child: NutritionChart(rows: wrapper, basis: 'Per 100 g'),
          ),
          const SizedBox(height: 10),
          const Text(
            'Partial panel for this barcode. The earlier catalogue entry has a different pack size.',
          ),
          const SizedBox(height: 12),
        ],
        _PackOptions(
          product: pack,
          repository: widget.repository,
          selectCurrent: true,
        ),
        const SizedBox(height: 12),
      ],
      if ((_reviewPack == null && listing?.metadata['pack_notice'] == null) ||
          report.nutrients.isNotEmpty ||
          sourcedTable != null)
        nutrition,
      if (listing != null) ...[
        if (listing.metadata['pack_family'] is String)
          _PackOptions(product: listing, repository: widget.repository),
        _listingCard(listing),
      ],
    ];
    final lower = <Widget>[
      if (report.sugar != null) ...[
        const StudioSectionTitle(StudioSection.sugar, 'Sugar reality'),
        _SugarReality(sugar: report.sugar!),
      ],
      const StudioSectionTitle(StudioSection.claims, 'Claim check'),
      if (printed != null) _PackStatements(product: printed),
      if (listing != null && listing.packStatements.isNotEmpty) ...[
        _PackStatements(product: listing),
        const SizedBox(height: 12),
      ],
      claims,
    ];
    final supporting = <Widget>[
      if (widget.repository != null && report.barcode != null)
        _CatalogueClaims(
          repository: widget.repository!,
          barcode: report.barcode!,
          claims: widget.frontClaims,
        ),
      if (widget.repository != null && report.barcode != null)
        _ProductSupplements(
          repository: widget.repository!,
          barcode: report.barcode!,
        ),
      if (!report.isHistorical) ...[
        const StudioSectionTitle(StudioSection.sources, 'Catalogue update'),
        StatusNotice(
          title: _storageTitle(report.storageStatus),
          message: _storageMessage(report.storageStatus),
        ),
      ],
    ];
    return ProductResultsLayout(
      asideSection: StudioSection.ingredients,
      main: [...core, ...lower],
      aside: [
        if (showReferenceIngredients) ...[
          Text(
            'Retailer reference · ${printed.quantity}',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          const Text(
            'The wrapper shows different nutrition values. Check your pack for ingredients and allergens.',
          ),
          const SizedBox(height: 12),
          _SourceDeclarations(product: printed),
        ] else if (showDeclarations)
          _SourceDeclarations(product: listing)
        else
          ResultsSurface(
            padding: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (report.ingredients.text case final text?)
                  IngredientGuide(text)
                else
                  const Text('Not declared in this source'),
                const SizedBox(height: 12),
                Text(
                  'Check the current package.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        if (report.ingredientInsights.isNotEmpty) ...[
          const StudioSectionTitle(
            StudioSection.ingredients,
            'Ingredient-function glossary',
          ),
          _IngredientPreview(report: report),
        ],
        if (!showDeclarations && !showReferenceIngredients) ...[
          const SizedBox(height: 14),
          allergen,
          const StudioSectionTitle(
            StudioSection.ingredients,
            'Ingredients & allergens',
            topSpacing: 16,
          ),
          ingredients,
        ],
        const SizedBox(height: 14),
        if (listing != null || printed != null)
          const Text('Original catalogue report'),
        unknown,
        const StudioSectionTitle(
          StudioSection.sources,
          'Source references',
          topSpacing: 16,
        ),
        sources,
        ...supporting,
      ],
      mobile: [
        ...core,
        const StudioSectionTitle(
          StudioSection.ingredients,
          'Ingredients & allergens',
        ),
        ingredients,
        const SizedBox(height: 12),
        allergen,
        const SizedBox(height: 14),
        unknown,
        const StudioSectionTitle(
          StudioSection.sources,
          'Source references',
          topSpacing: 16,
        ),
        sources,
        const SizedBox(height: 16),
        _IngredientPreview(report: report),
        ...lower,
        ...supporting,
      ],
    );
  }
}

class _ReportDeclarations extends StatefulWidget {
  const _ReportDeclarations({required this.report});
  final ProductReport report;
  @override
  State<_ReportDeclarations> createState() => _ReportDeclarationsState();
}

class _ReportDeclarationsState extends State<_ReportDeclarations> {
  bool _allergens = false;
  @override
  Widget build(BuildContext context) => ResultsSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: false,
              label: Text('Ingredients'),
              icon: Icon(Icons.eco_outlined),
            ),
            ButtonSegment(
              value: true,
              label: Text('Allergens'),
              icon: Icon(Icons.warning_amber_rounded),
            ),
          ],
          selected: {_allergens},
          onSelectionChanged: (selected) =>
              setState(() => _allergens = selected.single),
        ),
        const SizedBox(height: 16),
        if (_allergens) ...[
          _Declaration('Contains', widget.report.contains),
          const Divider(),
          _Declaration('May contain', widget.report.mayContain),
          const SizedBox(height: 12),
          const Text(
            'Missing allergen information does not mean allergy-safe. Read the current package.',
          ),
        ] else ...[
          _Declaration(
            'Printed ingredient declaration',
            widget.report.ingredients,
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => IngredientPage(report: widget.report),
              ),
            ),
            icon: const FeatureIcon('document-text', size: 20),
            label: const Text('Explore ingredient functions'),
          ),
        ],
      ],
    ),
  );
}

class _UnknownFacts extends StatefulWidget {
  const _UnknownFacts({required this.items});
  final List<String> items;
  @override
  State<_UnknownFacts> createState() => _UnknownFactsState();
}

class _UnknownFactsState extends State<_UnknownFacts> {
  bool _expanded = false;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = _expanded ? widget.items : widget.items.take(4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('What is still unknown', style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (widget.items.isEmpty)
              const Text('No additional missing fields were recorded.'),
            for (final item in shown)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: theme.brightness == Brightness.dark
                      ? const Color(0xff1d332b)
                      : const Color(0xffeaf7f1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Text(item, style: theme.textTheme.bodySmall),
              ),
            if (widget.items.length > 4)
              TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(
                  _expanded ? 'Show less' : '+${widget.items.length - 4} more',
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ReportSummary extends StatelessWidget {
  const _ReportSummary({required this.report});
  final ProductReport report;

  @override
  Widget build(BuildContext context) => ResultsSummaryCard(
    key: const Key('report-evidence-summary'),
    count: report.nutrients.where((item) => item.value != null).length,
    heading: report.isHistorical ? 'Dated catalogue facts' : 'Confirmed label',
    message: report.isHistorical
        ? 'Dated facts may differ from your package.'
        : 'Missing or conflicting facts stay unknown.',
    qualification: 'Recorded facts, not a health score.',
  );
}

class _EvidenceOverview extends StatelessWidget {
  const _EvidenceOverview({
    required this.report,
    this.listing,
    required this.showDeclarations,
  });
  final ResearchedProduct? listing;
  final bool showDeclarations;
  final ProductReport report;

  @override
  Widget build(BuildContext context) {
    final sourced =
        report.nutrients.isEmpty &&
        listing != null &&
        listing!.tables.isNotEmpty;
    final available = report.nutrients
        .where((item) => item.value != null)
        .length;
    final unknown = report.nutrients.length - available;
    return ResultsFactsGrid(
      children: [
        ResultsFact(
          icon: 'document-text',
          title: 'Nutrition facts',
          detail: sourced
              ? 'The dated listing includes a nutrition table for this barcode.'
              : '$available available${unknown == 0 ? '' : ' · $unknown unknown or unresolved'}',
          status: sourced
              ? 'Dated listing'
              : available > 0
              ? 'Recorded'
              : 'Unknown',
          uncertain: !sourced && available == 0,
        ),
        ResultsFact(
          icon: 'shield',
          title: 'Claim evidence',
          detail: report.claims.isEmpty
              ? 'No current-package claim assessments'
              : '${report.claims.length} recorded ${report.claims.length == 1 ? 'assessment' : 'assessments'}',
          status: report.claims.isEmpty
              ? 'Not assessed'
              : 'Checked against evidence',
          uncertain: report.claims.isEmpty,
        ),
        ResultsFact(
          icon: 'leaf',
          title: 'Ingredient declaration',
          detail: showDeclarations
              ? 'The ingredient list comes from the dated listing.'
              : report.ingredients.text == null
              ? 'No usable declaration available.'
              : report.ingredients.completeness == 'partial'
              ? 'Part of the printed declaration is available.'
              : 'The recorded ingredient text is available.',
          status: showDeclarations
              ? 'Dated listing'
              : report.ingredients.text == null
              ? 'Unknown'
              : report.ingredients.completeness == 'partial'
              ? 'Partial'
              : 'Recorded',
          uncertain: !showDeclarations && report.ingredients.text == null,
        ),
        ResultsFact(
          icon: 'history',
          title: 'Package context',
          detail: report.isHistorical
              ? 'Dates and sources stay attached.'
              : 'Package context preserved.',
          status: report.isHistorical
              ? 'Dated observations'
              : 'Confirmed package facts',
          uncertain: report.isHistorical,
        ),
      ],
    );
  }
}

class _IngredientPreview extends StatelessWidget {
  const _IngredientPreview({required this.report});
  final ProductReport report;

  @override
  Widget build(BuildContext context) => ResultsSurface(
    padding: 16,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const FeatureIcon('document-text', size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Ingredient insights',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text('Reviewed explanations of what matched ingredients do.'),
        if (report.ingredientInsights.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text('No reviewed glossary match for this label.'),
          ),
        for (final insight in report.ingredientInsights)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(insight.name),
            subtitle: Text('Label text: ${insight.matchedText}'),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(insight.function),
                ),
              ),
            ],
          ),
      ],
    ),
  );
}

class _ClaimRow extends StatelessWidget {
  const _ClaimRow(this.claim);
  final ReportClaimView claim;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (claim.status) {
      'supported' => theme.colorScheme.primary,
      'contradicted' => theme.colorScheme.error,
      _ => theme.colorScheme.onSurfaceVariant,
    };
    final icon = switch (claim.status) {
      'supported' => Icons.check_circle_outline,
      'contradicted' => Icons.cancel_outlined,
      _ => Icons.info_outline,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(claim.text, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _human(claim.status),
                  style: theme.textTheme.labelLarge?.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(claim.reason),
      ],
    );
  }
}

class _NutritionSnapshot extends StatelessWidget {
  const _NutritionSnapshot({required this.nutrients});
  final List<ReportNutrient> nutrients;

  @override
  Widget build(BuildContext context) {
    final basis = nutrients
        .where((row) => row.value != null)
        .firstOrNull
        ?.basisLabel;
    final multiple = nutrients.any(
      (row) => row.value != null && row.basisLabel != basis,
    );
    return ResultsSurface(
      key: const Key('report-nutrition-snapshot'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (nutrients.any((row) => row.state == 'conflict'))
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Sources disagree on some amounts. See the evidence below and check your pack.',
              ),
            )
          else if (basis == null)
            const Text(
              'No usable amounts were recorded. Check the nutrition table on the pack.',
            ),
          if (basis != null)
            NutritionChart(
              basis: basis,
              rows: [
                for (final row in nutrients)
                  if (row.basisLabel == basis)
                    {
                      'nutrient': row.name,
                      'value': row.value,
                      'unit': row.unit,
                      'qualifier': 'exact',
                    },
              ],
            ),
          if (multiple)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'More serving sizes or preparations are listed below.',
              ),
            ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          ExpansionTile(
            key: const Key('report-nutrient-evidence'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(top: 8),
            title: const Text('All nutrients, evidence & sources'),
            children: [
              for (var index = 0; index < nutrients.length; index++) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: _NutrientRow(nutrients[index]),
                ),
                if (index < nutrients.length - 1) const Divider(),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SugarReality extends StatelessWidget {
  const _SugarReality({required this.sugar});
  final SugarView sugar;

  @override
  Widget build(BuildContext context) => SectionCard(
    key: const Key('report-sugar-reality'),
    padding: 18,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.maxWidth >= 550 &&
            MediaQuery.textScalerOf(context).scale(14) <= 21;
        final artwork = SizedBox(
          width: wide ? 150 : 100,
          child: CornerArtwork(
            asset: 'assets/artwork/sugar-cubes.webp',
            height: wide ? 120 : 88,
          ),
        );
        final copy = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'About ${_number(sugar.cubes)} sugar cubes',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              '${_number(sugar.grams)} g total sugars · ${sugar.basisLabel}',
            ),
            const SizedBox(height: 10),
            const Text(
              'An approximate visual conversion using 4 g per cube. Total sugar alone does not tell us how much sugar was added.',
            ),
          ],
        );
        return wide
            ? Row(
                children: [
                  artwork,
                  const SizedBox(width: 20),
                  Expanded(child: copy),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [artwork, const SizedBox(height: 8), copy],
              );
      },
    ),
  );
}

class _NutrientRow extends StatelessWidget {
  const _NutrientRow(this.nutrient);

  final ReportNutrient nutrient;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 20,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(_human(nutrient.name), style: theme.textTheme.titleMedium),
            Text(
              nutrient.value == null
                  ? _human(nutrient.state)
                  : '${_number(nutrient.value!)} ${nutrient.unit}',
              style: theme.textTheme.titleLarge,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          nutrient.basisLabel,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (nutrient.evidenceState != null) ...[
          const SizedBox(height: 8),
          Text(
            _evidence(nutrient.evidenceState!),
            style: theme.textTheme.bodySmall,
          ),
        ],
        if (nutrient.observedOn != null) ...[
          const SizedBox(height: 6),
          Text('Observed ${nutrient.observedOn}'),
        ],
        if (nutrient.sourceUpdatedAt != null) ...[
          const SizedBox(height: 6),
          Text('Source updated ${nutrient.sourceUpdatedAt}'),
        ],
        if (nutrient.sourceIds.isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Source references'),
            children: [
              for (final source in nutrient.sourceIds)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ResultsSelectableText(source),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _Declaration extends StatelessWidget {
  const _Declaration(this.title, this.section);

  final String title;
  final ReportSection section;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Text(
        section.text ??
            '${_human(section.status)} — check the current package.',
      ),
      if (section.completeness == 'partial') ...[
        const SizedBox(height: 8),
        const Text('This declaration was only partially captured.'),
      ],
      if (section.evidenceState != null) ...[
        const SizedBox(height: 8),
        Text(_evidence(section.evidenceState!)),
      ],
      if (section.sourceIds.isNotEmpty)
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Declaration source references'),
          children: [
            for (final source in section.sourceIds)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ResultsSelectableText(source),
                ),
              ),
          ],
        ),
    ],
  );
}

class IngredientPage extends StatelessWidget {
  const IngredientPage({required this.report, super.key});

  final ProductReport report;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ingredient insights')),
    body: PageBody(
      children: [
        StatusNotice(
          title: 'What an ingredient does',
          message: 'These entries explain technological functions such as thickening or emulsifying. They do not establish health effects, allergy safety or permission for an Indian food category.',
          icon: Icons.menu_book_outlined,
        ),
        const StudioSectionTitle(
          StudioSection.ingredients,
          'Matched ingredient functions',
        ),
        if (report.ingredientInsights.isEmpty)
          const StatusNotice(
            title: 'No glossary match for this label',
            message: 'This glossary covers a limited set of reviewed entries. An unmatched ingredient is unknown, not harmful or safe.',
          )
        else
          for (final insight in report.ingredientInsights) ...[
            Card(
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
                childrenPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                title: Text(insight.name),
                subtitle: Text('Label text: ${insight.matchedText}'),
                children: [
                  if (insight.nameHi != null) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        insight.nameHi!,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(insight.function),
                  ),
                  if (insight.functionHi != null) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(insight.functionHi!),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Source references: ${insight.sourceIds.join(', ')}',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(insight.name),
                        content: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Matched label text: ${insight.matchedText}',
                              ),
                              const SizedBox(height: 16),
                              if (insight.nameHi != null) Text(insight.nameHi!),
                              Text(insight.function),
                              if (insight.functionHi != null)
                                Text(insight.functionHi!),
                              const SizedBox(height: 16),
                              const Text('Reviewed source references'),
                              for (final source in insight.sourceIds)
                                SelectableText(source),
                              for (final source in report.ingredientSources(
                                insight,
                              )) ...[
                                const SizedBox(height: 8),
                                Text(source['title'] as String),
                                Text('Reviewed ${source['reviewed_on']}'),
                                SelectableText(source['url'] as String),
                              ],
                              const SizedBox(height: 16),
                              const Text(
                                'This explains a technological function. It does not establish health effects, allergy safety, ingredient quantity or permission in a food category.',
                              ),
                            ],
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    ),
                    icon: const Icon(Icons.info_outline),
                    label: const Text('Read ingredient evidence'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        const StudioSectionTitle(
          StudioSection.ingredients,
          'Printed ingredient declaration',
        ),
        SectionCard(child: _Declaration('Ingredients', report.ingredients)),
      ],
    ),
  );
}

String _number(num value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value
          .toStringAsFixed(2)
          .replaceFirst(RegExp(r'0+$'), '')
          .replaceFirst(RegExp(r'\.$'), '');

String _human(String value) {
  final text = switch (value) {
    'sugars' => 'Total sugars',
    'added_sugars' => 'Added sugars',
    'energy' => 'Energy',
    _ => value.replaceAll('_', ' '),
  };
  return text.isEmpty
      ? 'Unknown'
      : '${text[0].toUpperCase()}${text.substring(1)}';
}

String _evidence(String value) => switch (value) {
  'open_food_facts_community_data' => 'Open Food Facts community observation',
  'submitter_confirmed_not_moderator_reviewed' =>
    'Submitter confirmed, unreviewed',
  'moderator_accepted_community_assertion' =>
    'Community assertion with recorded acceptance',
  'user_confirmed_label' => 'Your confirmed label',
  _ => _human(value),
};

String _storageTitle(String status) => switch (status) {
  'saved' => 'Structured facts saved automatically',
  'rate_limited' => 'Catalogue update limit reached',
  'conflict' => 'Conflicting catalogue facts',
  'needs_correction' => 'Some facts need correction',
  'authentication_required' => 'Automatic catalogue update could not sign in',
  _ => 'Catalogue update is unavailable',
};

String _storageMessage(String status) => switch (status) {
  'saved' => 'Your confirmed structured package facts were stored. Qualified community facts retain their evidence state; photos and raw text extraction are not shared.',
  'rate_limited' => 'The analysis is available. The structured catalogue update could not be saved within the current free-tier limits.',
  'conflict' => 'The analysis is available. Disagreements remain unresolved; one source is not silently substituted for another.',
  'needs_correction' => 'The analysis is available. Recheck the printed values before these facts can enter the shared catalogue.',
  'authentication_required' => 'The analysis is available. Automatic scanner sign-in failed, so structured facts were not saved.',
  _ => 'The analysis is available. Structured facts could not be stored at this time.',
};
