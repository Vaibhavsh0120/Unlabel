part of 'product_info_page.dart';

/// A separate report per pack. Amounts and declarations never cross sizes.
class _PackOptions extends StatefulWidget {
  const _PackOptions({
    required this.product,
    required this.repository,
    this.selectCurrent = false,
  });
  final ResearchedProduct product;
  final UnlabelRepository? repository;
  final bool selectCurrent;
  @override
  State<_PackOptions> createState() => _PackOptionsState();
}

class _PackOptionsState extends State<_PackOptions> {
  List<ResearchedCandidate>? _others;
  String? _loading;
  bool _error = false;

  Future<void> _open(ResearchedProduct product) async {
    final navigation = AppShellScope.maybeOf(context);
    await Navigator.of(context).push<void>(
      ShellContentRoute<void>(
        context: context,
        builder: (_) => ProductInfoPage.research(
          product: product,
          navigation: navigation,
          repository: widget.repository,
        ),
      ),
    );
  }

  Future<void> _lookup([ResearchedCandidate? selected]) async {
    final repository = widget.repository;
    if (repository == null || _loading != null) return;
    final product = widget.product;
    setState(() {
      _loading = selected?.entryId ?? 'sizes';
      _error = false;
    });
    try {
      if (selected != null) {
        final match = await repository.loadResearchProduct(selected.entryId);
        if (!mounted || widget.product != product) return;
        if (match.entryId != selected.entryId ||
            match.metadata['pack_family'] != product.metadata['pack_family'] ||
            match.quantity != selected.quantity) {
          setState(() => _error = true);
          return;
        }
        await _open(match);
      } else {
        final family = product.metadata['pack_family'] as String;
        final results = await repository.searchResearch(family);
        if (!mounted || widget.product != product) return;
        final sizes = product.metadata['quantity_variants'];
        setState(() {
          _others = results.candidates
              .where(
                (c) =>
                    c.brand == product.brand &&
                    c.entryId != product.entryId &&
                    c.quantity != product.quantity &&
                    sizes is List &&
                    sizes.contains(c.quantity),
              )
              .toList();
        });
      }
    } on AppFailure {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _loading = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final theme = Theme.of(context);
    final notice = product.metadata['pack_notice'];
    if (!widget.selectCurrent && widget.repository == null && notice == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ResultsSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.selectCurrent && product.wrapperRows.isEmpty) ...[
              Text('Choose your pack', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              Row(
                children: [
                  if (product.imageUrl != null) ...[
                    SizedBox.square(
                      dimension: 84,
                      child: Image.network(
                        product.imageUrl!,
                        fit: BoxFit.contain,
                        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                        semanticLabel: product.imageAttribution,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.inventory_2_outlined),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      '${product.metadata['pack_family']} · ${product.quantity}',
                    ),
                  ),
                ],
              ),
            ],
            if (notice is String &&
                product.wrapperRows.isEmpty &&
                product.referencePack == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(notice, style: theme.textTheme.bodyMedium),
              ),
            if (widget.selectCurrent)
              FilledButton.icon(
                onPressed: () => _open(product),
                icon: const Icon(Icons.article_outlined),
                label: Text('View ${product.quantity} label'),
              ),
            if (widget.repository != null)
              if (_others == null)
                TextButton.icon(
                  onPressed: _loading == null ? () => _lookup() : null,
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text('See other pack sizes'),
                )
              else if (_others!.isEmpty)
                const Text('No other pack sizes found.')
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final item in _others!)
                      ActionChip(
                        onPressed: _loading == null
                            ? () => _lookup(item)
                            : null,
                        label: Text(
                          '${item.quantity}${item.hasNutrition ? " · Nutrition" : ""}',
                        ),
                      ),
                  ],
                ),
            if (_loading != null) const LinearProgressIndicator(),
            if (_error) const Text('Could not load pack details. Try again.'),
          ],
        ),
      ),
    );
  }
}
