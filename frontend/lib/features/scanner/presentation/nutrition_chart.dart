import 'package:flutter/material.dart';

import '../../../core/models/nutrient_level.dart';
import 'sugar_cubes.dart';

/// Draws one table at a time. Each bar is an amount in grams, never a
/// percentage of daily intake. The full declaration stays in the report.
class NutritionChart extends StatelessWidget {
  const NutritionChart({
    required this.rows,
    required this.basis,
    this.showLevels = true,
    this.showCubes = true,
    super.key,
  });

  final List<Map<String, dynamic>> rows;
  final String basis;
  final bool showLevels, showCubes;

  static const _labels = {
    'energy': 'Energy',
    'sugars': 'Total sugars',
    'protein': 'Protein',
    'fat': 'Total fat',
    'saturated_fat': 'Saturated fat',
    'sodium': 'Sodium',
    'salt': 'Salt',
    'carbohydrates': 'Carbohydrates',
    'carbohydrates_total': 'Total carbs',
    'fibre': 'Fibre',
    'added_sugars': 'Added sugars',
    'trans_fat': 'Trans fat',
  };

  @override
  Widget build(BuildContext context) {
    final amounts = <_Amount>[];
    for (final entry in _labels.entries) {
      final matching = rows.where((row) => row['nutrient'] == entry.key);
      if (matching.length != 1) continue;
      final row = matching.single;
      final value = row['value'];
      final unit = row['unit'];
      if (value is! num ||
          !value.isFinite ||
          value < 0 ||
          unit is! String ||
          unit.isEmpty) {
        continue;
      }
      final prefix = switch (row['qualifier']) {
        'less_than' => '< ',
        'less_than_or_equal' => '≤ ',
        'greater_than' => '> ',
        'greater_than_or_equal' => '≥ ',
        'approximate' => '≈ ',
        'exact' => '',
        _ => null,
      };
      if (prefix == null) continue;
      amounts.add(_Amount(entry.key, entry.value, value, unit, prefix));
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final energy = amounts.where((a) => a.id == 'energy').firstOrNull;
    final values = amounts.where((a) => a != energy).take(6).toList();
    // basisDescription is generated from the validated table. Never
    // interpret free-form OCR text, a serving label, or a guessed mass.
    final base = basis.split(' · ').first.toLowerCase();
    final liquid = base == 'per 100 ml';
    final levels = <_Amount, LevelReference>{};
    if (showLevels && (liquid || base == 'per 100 g')) {
      for (final item in values) {
        if (item.prefix.isNotEmpty && item.prefix != '≈ ') continue;
        if (item.id == 'sodium' &&
            rows.any((r) => r['nutrient'] == 'salt' && r['value'] != null)) {
          continue;
        }
        final reference = LevelReference.forAmount(
          id: item.id,
          amount: item.value,
          unit: item.unit,
          liquid: liquid,
        );
        if (reference != null) levels[item] = reference;
      }
    }
    // Keep the clearest concentration signals in the first viewport.
    final ordered = [
      for (final band in [
        NutrientLevel.high,
        NutrientLevel.medium,
        NutrientLevel.low,
        null,
      ])
        ...values.where((item) => levels[item]?.level == band),
    ];
    final sugars = values
        .where((a) => a.id == 'sugars' && a.plottable)
        .firstOrNull;
    final drawCubes =
        showCubes &&
        showLevels &&
        sugars != null &&
        !base.contains('unknown') &&
        base.startsWith('per ');
    final bars = values.where(
      (a) => a.plottable && !basis.toLowerCase().contains('unknown'),
    );
    final largest = bars.fold<num>(
      0,
      (max, a) => a.value > max ? a.value : max,
    );
    final scale = [
      5,
      10,
      25,
      50,
      100,
      200,
      500,
      1000,
    ].where((n) => n >= largest).firstOrNull;
    final hasScale = largest > 0 && scale != null;
    final style = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
      height: 1.4,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (drawCubes) ...[
          SugarCubes(grams: sugars.value.toDouble(), basis: basis),
          if (energy != null) const SizedBox(height: 12),
        ],
        if (energy != null || !drawCubes)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              if (energy != null)
                Row(
                  key: const Key('nutrition-energy'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 44,
                      decoration: BoxDecoration(
                        color: theme.brightness == Brightness.light
                            ? const Color(0xffffefd9)
                            : const Color(0xff493327),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.local_fire_department_rounded,
                        size: 26,
                        color: theme.brightness == Brightness.light
                            ? const Color(0xffa5480b)
                            : const Color(0xffffbd75),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(energy.label, style: style),
                          Text(
                            energy.display,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              height: 1.22,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              Text(
                basis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        if (amounts.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text('See the individual rows below.'),
          ),
        if (values.isNotEmpty) const Divider(height: 28),
        for (final item in ordered)
          Padding(
            key: ValueKey('nutrition-${item.id}'),
            padding: EdgeInsets.only(bottom: item == ordered.last ? 0 : 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    Text(
                      item.label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0,
                      ),
                    ),
                    Wrap(
                      spacing: 9,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (levels[item] case final ref?)
                          _LevelBadge(ref.level),
                        Text(
                          item.display,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (hasScale && bars.contains(item)) ...[
                  const SizedBox(height: 6),
                  _GramsBar(
                    item: item,
                    scale: scale,
                    level: levels[item]?.level,
                  ),
                ],
              ],
            ),
          ),
        if (hasScale || levels.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              if (hasScale) Text('Bar scale  0–$scale g', style: style),
              if (levels.isNotEmpty)
                TextButton.icon(
                  icon: const Icon(Icons.info_outline, size: 16),
                  label: const Text('How levels work'),
                  onPressed: () => _explain(context, levels, liquid),
                ),
            ],
          ),
          if (levels.values.any((ref) => ref.saltGrams != null))
            Text('Sodium level uses the salt equivalent.', style: style),
        ],
      ],
    );
  }
}

void _explain(
  BuildContext context,
  Map<_Amount, LevelReference> levels,
  bool liquid,
) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('How levels work'),
      scrollable: true,
      content: SizedBox(
        width: 380,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'UK ${liquid ? "drink" : "food"} reference per ${liquid ? "100 ml" : "100 g"}. Compare the same amounts across packs. Your portion can differ.',
            ),
            for (final entry in levels.entries) ...[
              const Divider(height: 26),
              Text(
                entry.value.saltGrams == null
                    ? entry.key.label
                    : 'Salt equivalent',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (entry.value.saltGrams case final grams?)
                Text(
                  '${entry.key.display} sodium ≈ ${grams.toStringAsFixed(3)} g salt. Multiply sodium in grams by 2.5.',
                ),
              Text(
                'Low up to ${entry.value.low} g · High above ${entry.value.high} g',
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'Amounts in between are medium. Approximate figures use the displayed value. Bounds and missing amounts have no level.',
            ),
            const SizedBox(height: 12),
            Text(
              'UK Department of Health · Front of pack nutrition labelling guide, tables 2 and 3. These concentration bands give context only. They do not rate the food or assess Indian compliance.',
              style: Theme.of(context).textTheme.bodySmall,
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
  );
}

Color _ink(NutrientLevel level, bool dark) => switch (level) {
  NutrientLevel.low => dark ? const Color(0xff75e3b2) : const Color(0xff0a694d),
  NutrientLevel.medium =>
    dark ? const Color(0xffffce74) : const Color(0xff825100),
  NutrientLevel.high =>
    dark ? const Color(0xffff9994) : const Color(0xffac3134),
};

class _LevelBadge extends StatelessWidget {
  const _LevelBadge(this.level);
  final NutrientLevel level;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = _ink(level, dark);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(7),
        color: level == NutrientLevel.medium && !dark
            ? const Color(0xffffefc5)
            : color.withValues(alpha: dark ? .13 : .095),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        child: Text(
          switch (level) {
            NutrientLevel.low => 'Low',
            NutrientLevel.medium => 'Medium',
            NutrientLevel.high => 'High',
          },
          style: TextStyle(
            color: color,
            fontSize: 12,
            height: 1.24,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}

class _Amount {
  const _Amount(this.id, this.label, this.value, this.unit, this.prefix);
  final String id, label, unit, prefix;
  final num value;
  String get display =>
      '$prefix${value.toString().replaceFirst(RegExp(r'\.0$'), '')} $unit';
  bool get plottable => unit == 'g' && (prefix.isEmpty || prefix == '≈ ');
}

class _GramsBar extends StatelessWidget {
  const _GramsBar({required this.item, required this.scale, this.level});
  final _Amount item;
  final NutrientLevel? level;
  final int scale;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = level != null
        ? (level == NutrientLevel.medium && !dark
              ? const Color(0xffd59319)
              : _ink(level!, dark))
        : dark
        ? const Color(0xff8cb9de)
        : const Color(0xff527997);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: ColoredBox(
          color: color.withValues(alpha: dark ? .18 : .115),
          child: TweenAnimationBuilder<double>(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic,
            tween: Tween(begin: 0, end: item.value / scale),
            builder: (context, fraction, child) => FractionallySizedBox(
              key: ValueKey('bar-${item.id}'),
              alignment: AlignmentDirectional.centerStart,
              widthFactor: fraction,
              child: child,
            ),
            child: Container(
              height: 7,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
