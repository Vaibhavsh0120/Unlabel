import 'package:flutter/material.dart';

import '../../../core/models/ingredient_highlights.dart';
import 'product_results_layout.dart';

/// Separate the reading aid from the original, selectable source wording.
class IngredientGuide extends StatefulWidget {
  const IngredientGuide(this.text, {super.key});
  final String text;
  @override
  State<IngredientGuide> createState() => _IngredientGuideState();
}

class _IngredientGuideState extends State<IngredientGuide> {
  bool _more = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = ingredientHighlights(widget.text);
    final preview = <IngredientHighlight>[];
    for (final item in items) {
      if (preview.length == 4) break;
      if (!preview.any((shown) => shown.kind == item.kind)) preview.add(item);
    }
    final visible = _more ? items : preview;
    final long = widget.text.length > 145;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (items.isNotEmpty) ...[
          Text(
            'Ingredient highlights',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          for (final item in visible) ...[
            _IngredientLine(item),
            if (item != visible.last) const Divider(height: 1),
          ],
          if (items.length > preview.length)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => setState(() => _more = !_more),
                icon: Icon(_more ? Icons.expand_less : Icons.expand_more),
                label: Text(
                  _more
                      ? 'Fewer highlights'
                      : 'Show ${items.length - preview.length} more',
                ),
              ),
            ),
          if (visible.any((item) => item.kind == 'additive'))
            Text(
              'Additive functions · Codex GSFA',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          const Divider(height: 22),
        ],
        if (long && items.isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 10),
            title: Text(
              'Read full ingredient list',
              style: theme.textTheme.titleSmall,
            ),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            children: [_Wording(widget.text)],
          )
        else
          _Wording(widget.text),
      ],
    );
  }
}

class _IngredientLine extends StatelessWidget {
  const _IngredientLine(this.item);
  final IngredientHighlight item;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = switch (item.kind) {
      'sugar' => Icons.view_in_ar_outlined,
      'oil' => Icons.water_drop_outlined,
      'salt' => Icons.scatter_plot_outlined,
      'grain' => Icons.grain_rounded,
      _ => Icons.science_outlined,
    };
    final color = item.kind == 'additive'
        ? (theme.brightness == Brightness.dark
              ? const Color(0xffa6caff)
              : const Color(0xff375a91))
        : theme.colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: color.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Icon(icon, color: color, size: 18),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title.substring(0, 1).toUpperCase() +
                      item.title.substring(1),
                  style: theme.textTheme.titleSmall?.copyWith(
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Wording extends StatelessWidget {
  const _Wording(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium?.copyWith(
      height: 1.55,
      letterSpacing: 0,
    );
    // Preserve all source characters. Break only at named component headings,
    // never at arbitrary commas inside percentages or additive groups.
    final headings = RegExp(
      r"\b(noodles|masala ['’]?tastemaker['’]?|seasoning|sauce|coating|filling|biscuit|cream)\s*:",
      caseSensitive: false,
    ).allMatches(text).toList();
    if (headings.isEmpty) return ResultsSelectableText(text, style: style);
    return SelectableText.rich(
      TextSpan(
        style: style,
        children: [
          if (headings.first.start != 0)
            TextSpan(text: text.substring(0, headings.first.start)),
          for (var i = 0; i < headings.length; i++) ...[
            if (i > 0) const TextSpan(text: '\n\n'),
            TextSpan(
              text: headings[i].group(0),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.primary,
              ),
            ),
            TextSpan(
              text:
                  '\n${text.substring(headings[i].end, i + 1 < headings.length ? headings[i + 1].start : text.length).trim()}',
            ),
          ],
        ],
      ),
    );
  }
}
