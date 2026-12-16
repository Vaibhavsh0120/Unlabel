import 'package:flutter/material.dart';

import 'package:flutter/services.dart';

import '../../../core/layout/window_layout.dart';
import '../../../core/models/comparison_product.dart';
import 'ui_components.dart';
import 'label_studio_layout.dart';
import 'app_shell.dart';

/// One responsive composition for confirmed, researched and machine-read facts.
/// The views supply their own evidence status; this layout invents no scores.
class ProductResultsLayout extends StatelessWidget {
  const ProductResultsLayout({
    required this.main,
    required this.aside,
    this.mobile,
    this.asideSection = StudioSection.sources,
    super.key,
  });
  final List<Widget> main, aside;
  final List<Widget>? mobile;
  final StudioSection asideSection;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final base = Theme.of(context);
      final body = base.textTheme.apply(fontFamily: 'Inter');
      final compact = constraints.maxWidth < 600;
      final typography = body.copyWith(
        headlineLarge: body.headlineLarge?.copyWith(fontFamily: 'Manrope'),
        headlineMedium: body.headlineMedium?.copyWith(fontFamily: 'Manrope'),
        headlineSmall: body.headlineSmall?.copyWith(fontFamily: 'Manrope'),
        titleLarge: body.titleLarge?.copyWith(
          fontFamily: 'Manrope',
          fontSize: compact ? 18 : 22,
        ),
        titleMedium: body.titleMedium?.copyWith(
          fontFamily: 'Manrope',
          fontSize: compact ? 14 : 16,
        ),
        titleSmall: body.titleSmall?.copyWith(
          fontFamily: 'Manrope',
          fontSize: compact ? 14 : 14,
        ),
        bodyLarge: body.bodyLarge?.copyWith(fontSize: compact ? 14 : 16),
        bodyMedium: body.bodyMedium?.copyWith(fontSize: compact ? 14 : 14),
        bodySmall: body.bodySmall?.copyWith(fontSize: compact ? 12 : 12),
      );
      return Theme(
        data: base.copyWith(textTheme: typography),
        child: Material(color: base.colorScheme.surface, child: _studio()),
      );
    },
  );

  Widget _studio() {
    final blocks = <StudioBlock>[];
    Widget? header;
    void collect(
      List<Widget> widgets,
      StudioSection initial,
      String initialTitle,
    ) {
      var section = initial;
      var title = initialTitle;
      var children = <Widget>[];
      void flush() {
        if (children.any((w) => w is! SizedBox)) {
          blocks.add(StudioBlock(section, title, children));
        }
        children = <Widget>[];
      }

      for (final widget in widgets) {
        if (widget is SizedBox && children.isEmpty && widget.child == null) {
          continue;
        }
        if (widget is ResultsIdentityCard && header == null) {
          header = widget;
          continue;
        }
        if (widget is StudioSectionTitle) {
          flush();
          section = widget.section;
          title = widget.title;
        } else {
          children.add(widget);
        }
      }
      flush();
    }

    collect(main, StudioSection.overview, 'Evidence summary');
    collect(
      aside,
      asideSection,
      asideSection == StudioSection.ingredients
          ? 'Ingredients'
          : 'More product context',
    );
    return LabelStudioLayout(
      header: header ?? const SizedBox.shrink(),
      blocks: blocks,
    );
  }
}

/// A single table only: original units, qualifiers and basis remain attached.
class ResultsNutrientGrid extends StatelessWidget {
  const ResultsNutrientGrid({
    required this.rows,
    required this.basis,
    super.key,
  });
  final List<Map<String, dynamic>> rows;
  final String basis;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      padding: 12,
      child: LayoutBuilder(
        builder: (context, area) {
          final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
          final count = area.maxWidth >= 650 * scale
              ? 4
              : area.maxWidth >= 252 * scale
              ? 2
              : 1;
          final tiles = [
            for (final entry in const [
              ('energy', 'Energy', Icons.local_fire_department_outlined),
              ('protein', 'Protein', Icons.fitness_center_outlined),
              ('sugars', 'Total sugars', Icons.view_in_ar_outlined),
              ('fat', 'Fat', Icons.water_drop_outlined),
              ('carbohydrates', 'Carbohydrates', Icons.grain_outlined),
              ('carbohydrates_total', 'Total carbs', Icons.grain_outlined),
              ('fibre', 'Fibre', Icons.eco_outlined),
              ('sodium', 'Sodium', Icons.scatter_plot_outlined),
              ('added_sugars', 'Added sugars', Icons.view_in_ar_outlined),
              ('saturated_fat', 'Saturated fat', Icons.water_drop_outlined),
            ])
              if (_value(entry.$1) != 'Unknown') entry,
          ].take(4).toList();
          final columns = tiles.length < count ? tiles.length : count;
          if (columns == 0) {
            return Text('See the individual rows below. $basis');
          }
          final width = (area.maxWidth - 10 * (columns - 1)) / columns;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (key, title, icon) in tiles)
                    SizedBox(
                      width: width,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer.withValues(
                            alpha: .45,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              icon,
                              size: 21,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(height: 8),
                            Text(title, style: theme.textTheme.bodySmall),
                            Text(
                              _value(key),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(basis, style: theme.textTheme.bodySmall),
            ],
          );
        },
      ),
    );
  }

  String _value(String key) {
    final matching = rows.where((row) => row['nutrient'] == key).toList();
    if (matching.length != 1 ||
        matching.single['value'] == null ||
        matching.single['qualifier'] == 'unknown') {
      return 'Unknown';
    }
    final row = matching.single;
    final prefix = switch (row['qualifier']) {
      'less_than' => '< ',
      'less_than_or_equal' => '≤ ',
      'greater_than' => '> ',
      'greater_than_or_equal' => '≥ ',
      'approximate' => '≈ ',
      _ => '',
    };
    final amount = row['value'].toString().replaceFirst(RegExp(r'\.0$'), '');
    return '$prefix$amount ${row['unit'] ?? ''}'.trim();
  }
}

class ResultsIdentityCard extends StatelessWidget {
  const ResultsIdentityCard({
    required this.name,
    this.brand,
    this.variant,
    this.quantity,
    this.photo,
    this.imageUrl,
    this.imageDescription,
    this.actions,
    this.comparison,
    this.barcode,
    super.key,
  });
  final String name;
  final String? brand, variant, quantity, imageUrl, imageDescription, barcode;
  final Uint8List? photo;
  final Widget? actions;
  final ComparisonProduct? comparison;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final theme = base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        onSurface: Colors.white,
        onSurfaceVariant: const Color(0xffd8f4e8),
        primary: Colors.white,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
    );
    final compact = !WindowLayout.desktop(context);
    final navigation = AppShellScope.maybeOf(context);
    final controls = <Widget>[
      ?actions,
      if (navigation != null && comparison != null)
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xff155b4b),
          ),
          onPressed: () {
            if (navigation.onCompare case final compare?) {
              compare(comparison!);
            } else {
              navigation.onSelect(2);
            }
          },
          icon: const Icon(Icons.compare_arrows),
          label: const Text('Compare'),
        ),
    ];
    final combinedActions = controls.isEmpty
        ? null
        : compact &&
              MediaQuery.sizeOf(context).width >= 350 &&
              MediaQuery.textScalerOf(context).scale(16) < 20
        ? Row(
            children: [
              for (var i = 0; i < controls.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: controls[i]),
              ],
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < controls.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                controls[i],
              ],
            ],
          );
    final fallback = Semantics(
      label: 'Product photo unavailable',
      child: const Center(
        child: Icon(
          Icons.inventory_2_outlined,
          size: 36,
          color: Color(0xff155b4b),
        ),
      ),
    );
    final thumbnail = ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox.square(
        dimension: photo == null && imageUrl == null
            ? (compact ? 76 : 132)
            : compact
            ? (MediaQuery.sizeOf(context).width * .33).clamp(100.0, 158.0)
            : 192,
        child: ColoredBox(
          color: const Color(0xfff4f8f6),
          child: photo != null
              ? Image.memory(
                  photo!,
                  fit: BoxFit.contain,
                  semanticLabel: 'Your session photo of $name',
                  errorBuilder: (_, _, _) => fallback,
                )
              : imageUrl != null
              ? Image.network(
                  imageUrl!,
                  webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                  fit: BoxFit.contain,
                  semanticLabel: imageDescription ?? 'Product photo of $name',
                  loadingBuilder: (_, child, progress) =>
                      progress == null ? child : fallback,
                  errorBuilder: (_, _, _) => fallback,
                )
              : fallback,
        ),
      ),
    );
    final image = imageUrl != null && photo == null
        ? ExpandableProductPhoto(name: name, url: imageUrl!, child: thumbnail)
        : thumbnail;
    final barcodeLine = barcode == null
        ? null
        : Row(
            children: [
              const FeatureIcon('barcode', size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Semantics(
                  label: 'Barcode $barcode',
                  child: ExcludeSemantics(
                    child: Text(barcode!, style: theme.textTheme.bodySmall),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Copy barcode',
                onPressed: () async {
                  try {
                    await Clipboard.setData(ClipboardData(text: barcode!));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Barcode copied')),
                      );
                    }
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Could not copy barcode')),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.copy_outlined, size: 17),
              ),
            ],
          );
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: compact ? 21 : 30,
            fontWeight: FontWeight.w800,
            height: 1.22,
          ),
        ),
        if (brand != null &&
            !name.toLowerCase().startsWith(brand!.toLowerCase())) ...[
          const SizedBox(height: 4),
          Text(brand!, style: theme.textTheme.bodyLarge),
        ],
        if (variant != null &&
            !name.toLowerCase().contains(variant!.toLowerCase()))
          Text(variant!, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 6),
        Text(
          quantity ?? 'Pack size unknown',
          style: theme.textTheme.bodyMedium,
        ),
        if (!compact && barcodeLine != null) barcodeLine,
      ],
    );
    return Theme(
      data: theme,
      child: Container(
        padding: EdgeInsets.all(compact ? 18 : 26),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff0c4239), Color(0xff155b4b), Color(0xff206957)],
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final stack =
                    constraints.maxWidth <
                        (photo != null || imageUrl != null ? 286 : 248) ||
                    MediaQuery.textScalerOf(context).scale(16) >= 28;
                final identity = stack
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [image, const SizedBox(height: 12), copy],
                      )
                    : Row(
                        children: [
                          image,
                          const SizedBox(width: 16),
                          Expanded(child: copy),
                        ],
                      );
                if (combinedActions == null) {
                  return compact && barcodeLine != null
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            identity,
                            const SizedBox(height: 8),
                            barcodeLine,
                          ],
                        )
                      : identity;
                }
                return WindowLayout.desktop(context) &&
                        constraints.maxWidth >= 680 &&
                        !stack
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: identity),
                          const SizedBox(width: 16),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 220),
                            child: combinedActions,
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          identity,
                          if (compact && barcodeLine != null) ...[
                            const SizedBox(height: 6),
                            barcodeLine,
                          ],
                          const SizedBox(height: 12),
                          combinedActions,
                        ],
                      );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class ResultsSummaryCard extends StatelessWidget {
  const ResultsSummaryCard({
    required this.count,
    required this.heading,
    required this.message,
    required this.qualification,
    super.key,
  });
  final int count;
  final String heading, message, qualification;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ResultsSurface(
      padding: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.fact_check_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(heading, style: theme.textTheme.titleMedium),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(message),
          const SizedBox(height: 8),
          Text(
            count == 1 ? '1 recorded fact' : '$count recorded facts',
            style: theme.textTheme.labelMedium,
          ),
          const Divider(height: 24),
          Text(qualification, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class ResultsSurface extends StatelessWidget {
  const ResultsSurface({required this.child, this.padding = 16, super.key});
  final Widget child;
  final double padding;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [const Color(0xff1a252a), const Color(0xff121a1e)]
              : [Colors.white, const Color(0xfff3faf6)],
        ),
      ),
      child: Padding(padding: EdgeInsets.all(padding), child: child),
    );
  }
}

class ResultsFact extends StatelessWidget {
  const ResultsFact({
    required this.icon,
    required this.title,
    required this.detail,
    required this.status,
    this.uncertain = false,
    this.grouped = false,
    super.key,
  });
  final String icon, title, detail, status;
  final bool uncertain, grouped;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ResultsSurface(
      padding: 12,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 180;
          final symbol = Container(
            width: compact ? 34 : 46,
            height: compact ? 34 : 46,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Center(child: FeatureIcon(icon, size: compact ? 22 : 26)),
          );
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 6),
              Text(detail, style: theme.textTheme.bodySmall),
              const SizedBox(height: 8),
              Text(
                status,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: uncertain
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.primary,
                ),
              ),
            ],
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              symbol,
              const SizedBox(width: 8),
              Expanded(child: copy),
            ],
          );
        },
      ),
    );
  }
}

class ResultsFactsGrid extends StatelessWidget {
  const ResultsFactsGrid({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final regularText = MediaQuery.textScalerOf(context).scale(16) < 23;
      final columns = !regularText || constraints.maxWidth < 340
          ? 1
          : constraints.maxWidth >= 760
          ? 4
          : 2;
      final width = (constraints.maxWidth - 10 * (columns - 1)) / columns;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

/// A readable label on Flutter web as well as pointer-selectable package text.
class ResultsSelectableText extends StatelessWidget {
  const ResultsSelectableText(this.text, {this.style, super.key});
  final String text;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: text,
    excludeSemantics: true,
    child: SelectableText(text, style: style),
  );
}

class ResultsAllergenNotice extends StatelessWidget {
  const ResultsAllergenNotice({
    required this.contains,
    required this.mayContain,
    super.key,
  });
  final String? contains, mayContain;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final declared = contains != null || mayContain != null;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: declared
            ? theme.colorScheme.errorContainer
            : (theme.brightness == Brightness.dark
                  ? const Color(0xff302717)
                  : const Color(0xfffff4dc)),
        border: Border.all(
          color: declared
              ? theme.colorScheme.error.withValues(alpha: .3)
              : const Color(0xffb88426),
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            declared ? Icons.warning_amber_rounded : Icons.error_outline,
            size: 32,
            color: declared
                ? theme.colorScheme.onErrorContainer
                : (theme.brightness == Brightness.dark
                      ? const Color(0xffffbf5a)
                      : const Color(0xff8b5900)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  declared
                      ? 'Allergen declarations'
                      : 'Allergen information unknown',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                if (contains != null)
                  Text(
                    RegExp(
                          r'^contains?\b',
                          caseSensitive: false,
                        ).hasMatch(contains!)
                        ? contains!
                        : 'Contains: $contains',
                  ),
                if (mayContain != null)
                  Text(
                    RegExp(
                          r'^may contain\b',
                          caseSensitive: false,
                        ).hasMatch(mayContain!)
                        ? mayContain!
                        : 'May contain: $mayContain',
                  ),
                const SizedBox(height: 6),
                const Text(
                  'Check your current package. Missing information does not mean allergy-safe.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
