/// A short reading aid for a term printed in an ingredient list.
final class IngredientHighlight {
  const IngredientHighlight({
    required this.title,
    required this.detail,
    required this.kind,
  });

  final String title;
  final String detail;
  final String kind;
}

final _space = RegExp(r'\s+');
RegExp _pattern(String source) => RegExp(source, caseSensitive: false);

final _heading = _pattern(r'\bingredients? *[:-] *');
final _otherSection = _pattern(
  r'\b(?:allergens?|allergy|may (?:also )?contains?|contains? traces|'
  r'manufactured|processed in|packed in|also handles?|nutrition(?:al)?|'
  r'serving|storage|directions|how to use|per 100 *(?:g|ml))\b',
);
final _nonIngredient = _pattern(
  r"\b(?:no|not|without|zero|free (?:of|from)|doesn['’]t contain|"
  r'low|less|reduced|avoid|made with|add to taste|use instead of)\b[^;.]*',
);
final _start = _pattern(
  r'(?:[,;:(&\[+]|\.(?= )| and |^) *(?:(?:noodles|(?:masala )?tastemaker) +)?',
);
// A name must end at an item boundary or before a declared percentage.
const _end = r'(?= *(?:$|[,;:&+)\]]|\.(?: |$)|and\b))';
const _percentage =
    r'(?=(?: *\( *| +)(?!0+(?:\.0+)? *%)[0-9]+(?:\.[0-9]+)? *%)';

class _Ingredient {
  _Ingredient(String name, this.kind, this.detail)
    : pattern = _pattern('(?:$name)(?:$_end|$_percentage)');

  final RegExp pattern;
  final String kind;
  final String detail;
}

final _ingredients = [
  _Ingredient(
    r'refined wheat flour(?: *\( *maida *\))?|maida',
    'grain',
    'Maida is refined wheat flour.',
  ),
  _Ingredient(
    r'(?:whole )?wheat flour(?: *\( *atta *\))?|atta|'
        r'(?:rice|corn|maize|oat|ragi|sorghum|millet) (?:flour|meal|grits)',
    'grain',
    'A grain ingredient that helps give the food its texture.',
  ),
  _Ingredient(
    r'(?:edible )?(?:refined |high oleic )?'
        r'(?:palm *olein(?: oil)?|(?:palm|rice *bran|sunflower|soybean|'
        r'soya *bean|groundnut|mustard|corn|coconut|canola|olive) oil|'
        r'vegetable oil(?: *\( *(?:palm(?: *olein)?|rice *bran|'
        r'sunflower|soybean|groundnut|corn)(?: oil)? *\))?)',
    'oil',
    'Look at saturated fat for the whole product.',
  ),
  _Ingredient(
    r'(?:edible )?(?:(?:[il]odi[sz]ed|common|rock|sea|black|table) )?salt',
    'salt',
    'The sodium figure includes sodium from all ingredients.',
  ),
  _Ingredient(
    r'(?:(?:brown|white|cane|refined|invert) )?sugar(?: syrup| *\( *sucrose *\))?|'
        r'sucrose|dextrose|fructose|glucose(?: syrup)?',
    'sugar',
    'Check total sugars and added sugars in the nutrition table.',
  ),
];

// Keep functions, aliases and supported subtypes aligned with glossary-v2.md.
class _Additive {
  _Additive(this.name, String aliases, this.detail)
    : pattern = _pattern('(?:$aliases)$_end');

  final String name;
  final RegExp pattern;
  final String detail;
}

final _additives = {
  '322(i)': _Additive(
    'Lecithin',
    r'(?:(?:soy|soya|sunflower) )?lecithin|लेसिथिन',
    'An emulsifier that helps oil and water stay mixed.',
  ),
  '330': _Additive(
    'Citric acid',
    r'citric acid|साइट्रिक (?:अम्ल|एसिड)',
    'Helps adjust the acidity of a food.',
  ),
  '415': _Additive(
    'Xanthan gum',
    r'xanthan gum|ज़?ैंथन गम',
    'A thickener and stabiliser that helps maintain texture.',
  ),
  '412': _Additive(
    'Guar gum',
    r'guar gum|ग्वार गम',
    'A thickener and stabiliser that helps keep mixtures even.',
  ),
  '211': _Additive(
    'Sodium benzoate',
    r'sodium benzoate|सोडियम बेंजोएट',
    'Used as a preservative.',
  ),
  '202': _Additive(
    'Potassium sorbate',
    r'potassium sorbate|पोटैशियम सोर्बेट',
    'Used as a preservative.',
  ),
};
const _prefix = r'(?:INS|E)(?: *-)? *';
const _number = r'[0-9]{3,4}(?: *\( *[ivx]+ *\)|[a-z])?';
const _token = '(?:$_prefix)?$_number';
final _singleCode = _pattern('$_prefix($_number)$_end');
// Unprefixed numbers are only useful when their function is clear.
const _groupCodes = {
  'thickener': {'412', '415'},
  'stabiliser': {'412', '415'},
  'stabilizer': {'412', '415'},
  'acidity regulator': {'330'},
  'emulsifier': {'322(i)'},
  'preservative': {'211', '202'},
};
final _roles = _groupCodes.keys.join('|');
final _group = _pattern(
  '($_roles)s? *'
  r'[:\-]? *[\[(] *'
  '($_token(?: *(?:,|&|and) *$_token)*)'
  r' *[\])]'
  '$_end',
);
final _groupCode = _pattern('(?:$_prefix)?($_number)');

/// Highlights only recognised list items, preserving first occurrence order.
/// Bare numbers are considered only inside an explicit additive group.
List<IngredientHighlight> ingredientHighlights(String text) {
  final normalized = text.replaceAll(_space, ' ').trim();
  final start = _heading.firstMatch(normalized)?.end ?? 0;
  final list = normalized.substring(start);
  // Keep a barrier so that removing "not added" cannot turn "Sugar not
  // added" into an affirmative ingredient at the end of a list.
  final items = list
      .substring(0, _otherSection.firstMatch(list)?.start)
      .replaceAll(_nonIngredient, '!');
  final result = <String, IngredientHighlight>{};

  void additive(String code, [String? label]) {
    final entry = _additives[code];
    if (entry == null) return;
    final name = entry.name;
    result.putIfAbsent(
      code,
      () => IngredientHighlight(
        title: label ?? '$name (INS $code)',
        detail: entry.detail,
        kind: 'additive',
      ),
    );
  }

  var consumed = 0;
  for (final boundary in _start.allMatches(items)) {
    final at = boundary.end;
    if (at < consumed) continue;
    final group = _group.matchAsPrefix(items, at);
    if (group != null) {
      final supported = _groupCodes[group[1]!.toLowerCase()]!;
      for (final match in _groupCode.allMatches(group[2]!)) {
        final number = match[1]!.replaceAll(' ', '').toLowerCase();
        if (supported.contains(number)) additive(number);
      }
      consumed = group.end;
      continue;
    }
    final code = _singleCode.matchAsPrefix(items, at);
    if (code != null) {
      additive(code[1]!.replaceAll(' ', '').toLowerCase());
      continue;
    }
    for (final entry in _additives.entries) {
      final match = entry.value.pattern.matchAsPrefix(items, at);
      if (match != null) additive(entry.key, match[0]);
    }
    for (final ingredient in _ingredients) {
      final match = ingredient.pattern.matchAsPrefix(items, at);
      if (match == null) continue;
      final title = match[0]!;
      result.putIfAbsent(
        title.toLowerCase(),
        () => IngredientHighlight(
          title: title,
          detail: ingredient.detail,
          kind: ingredient.kind,
        ),
      );
      consumed = match.end;
      break;
    }
  }
  return List.unmodifiable(result.values);
}
