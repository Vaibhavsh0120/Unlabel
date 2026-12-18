/// UK front-of-pack guide, tables 2 and 3. This is a concentration
/// comparison only. No serving, product score or Indian rule is inferred.
/// https://assets.publishing.service.gov.uk/media/5a80cd03ed915d74e33fc7c5/FoP_Nutrition_labelling_UK_guidance.pdf#page=19
enum NutrientLevel { low, medium, high }

class LevelReference {
  const LevelReference(this.low, this.high, this.level, {this.saltGrams});
  final num low, high;
  final NutrientLevel level;
  final double? saltGrams;

  static LevelReference? forAmount({
    required String id,
    required num amount,
    required String unit,
    required bool liquid,
  }) {
    if (!amount.isFinite || amount < 0) return null;
    final range = switch (id) {
      'fat' => liquid ? (1.5, 8.75) : (3, 17.5),
      'saturated_fat' => liquid ? (0.75, 2.5) : (1.5, 5),
      'sugars' => liquid ? (2.5, 11.25) : (5, 22.5),
      'salt' || 'sodium' => liquid ? (0.3, 0.75) : (0.3, 1.5),
      _ => null,
    };
    if (range == null) return null;
    final grams = switch (unit) {
      'g' => amount,
      'mg' when id == 'sodium' || id == 'salt' => amount / 1000,
      _ => null,
    };
    if (grams == null) return null;
    final salt = id == 'sodium' ? grams * 2.5 : null;
    final compared = salt ?? grams;
    return LevelReference(
      range.$1,
      range.$2,
      compared <= range.$1
          ? NutrientLevel.low
          : compared > range.$2
          ? NutrientLevel.high
          : NutrientLevel.medium,
      saltGrams: salt,
    );
  }
}
