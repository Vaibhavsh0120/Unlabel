import 'package:flutter_test/flutter_test.dart';
import 'package:unlabel/core/models/ingredient_highlights.dart';

List<String> titles(String text) =>
    ingredientHighlights(text).map((item) => item.title).toList();

void main() {
  test('reads Maggi ingredient groups in order, once per recognised term', () {
    const text =
        'Noodles: Refined  wheat\nflour (Maida) (72%), Palm oil, '
        'Iodized salt, Wheat gluten, Thickeners (508 & 412), '
        'Acidity regulators (501(i) & 500(i)) and Humectant (451(i)). '
        'Masala Tastemaker: Sugar, Iodized salt, Thickener (508), '
        'Flavour enhancer (635), Palm oil, Acidity regulator (330), Corn oil.';

    final items = ingredientHighlights(text);
    expect(items.map((item) => item.title), [
      'Refined wheat flour (Maida)',
      'Palm oil',
      'Iodized salt',
      'Guar gum (INS 412)',
      'Sugar',
      'Citric acid (INS 330)',
      'Corn oil',
    ]);
    expect(items.map((item) => item.kind), [
      'grain',
      'oil',
      'salt',
      'additive',
      'sugar',
      'additive',
      'oil',
    ]);
    expect(items[3].detail, contains('thickener'));
    expect(items[5].detail, contains('acidity'));
    expect(items.clear, throwsUnsupportedError);
  });

  test('retains the source case and wording inside composite ingredients', () {
    expect(
      titles(
        'Ingredients: Whole Wheat Flour (Atta) (86.2%), '
        'Edible Vegetable Oil (Palmolein Oil), '
        'Seasoning [Iodised Salt, Sugar (33%), Rice Flour], SUGAR.',
      ),
      [
        'Whole Wheat Flour (Atta)',
        'Edible Vegetable Oil (Palmolein Oil)',
        'Iodised Salt',
        'Sugar',
        'Rice Flour',
      ],
    );
    expect(titles('Edible Vegetable Oil (Rice Bran) and Iodised Salt.'), [
      'Edible Vegetable Oil (Rice Bran)',
      'Iodised Salt',
    ]);
    expect(titles('Noodles Refined Wheat Flour (Maida), lodized\nsalt.'), [
      'Refined Wheat Flour (Maida)',
      'lodized salt',
    ]);
  });

  test('limits explanations to the six reviewed Codex entries', () {
    expect(
      titles(
        'Emulsifier (INS 322(i)), Acidity regulator: INS-330, '
        'Stabilizers [E 415, 412], Preservatives (INS 211 and 202), '
        'Citric acid, Guar gum, E415, INS 202, Thickener (508)',
      ),
      [
        'Lecithin (INS 322(i))',
        'Citric acid (INS 330)',
        'Xanthan gum (INS 415)',
        'Guar gum (INS 412)',
        'Sodium benzoate (INS 211)',
        'Potassium sorbate (INS 202)',
      ],
    );
    expect(
      titles(
        'Soy Lecithin, Citric  acid, Xanthan gum, Guar Gum, '
        'Sodium Benzoate, Potassium sorbate',
      ),
      [
        'Soy Lecithin',
        'Citric acid',
        'Xanthan gum',
        'Guar Gum',
        'Sodium Benzoate',
        'Potassium sorbate',
      ],
    );
    expect(
      titles(
        'लेसिथिन, साइट्रिक अम्ल, ज़ैंथन गम, ग्वार गम, '
        'सोडियम बेंजोएट, पोटैशियम सोर्बेट',
      ),
      [
        'लेसिथिन',
        'साइट्रिक अम्ल',
        'ज़ैंथन गम',
        'ग्वार गम',
        'सोडियम बेंजोएट',
        'पोटैशियम सोर्बेट',
      ],
    );
  });

  test(
    'keeps known ingredients in mixed groups and leaves other numbers alone',
    () {
      expect(
        titles(
          'Acidity Regulators (330 & 500 (ii)), '
          'Thickeners (508, 412), Stabiliser (415), '
          'Emulsifiers [471 & 322(I)], Salt 1.5%, Sugar (0.3%)',
        ),
        [
          'Citric acid (INS 330)',
          'Guar gum (INS 412)',
          'Xanthan gum (INS 415)',
          'Lecithin (INS 322(i))',
          'Salt',
          'Sugar',
        ],
      );
      expect(
        titles('Thickener (330), Preservative (415), INS 33015%'),
        isEmpty,
      );
    },
  );

  test(
    'does not promote bare numbers, unsupported subtypes or partial words',
    () {
      for (final text in [
        '',
        '330, 415, 211, 202, 412',
        'Batch (330)',
        '500 g (412)',
        'Ingredients: 330 kcal, 412 mg, 211',
        'INS 3300',
        'INS 322',
        'INS 322(ii)',
        'E 322i',
        'Emulsifier (322)',
        'Emulsifier (322(ii))',
        'Thickeners (508 & 412(i))',
        'Acidity regulator (330a)',
        'E 330\u00a0(i)',
        'INS 415(i)',
        'E202 (ii)',
        'INS ४१२',
        'E４１２',
        'lecithinized',
        'xanthan gummies',
        'sodium benzoates',
        'citric acid\u200e',
        'lecithin\u0301',
        'INS 211\u200d0',
        'लेसिथिनी',
        'salt substitute',
        'Sugarcane juice, salted peanuts, palm oil flavour, Wheat gluten',
      ]) {
        expect(titles(text), isEmpty, reason: text);
      }
    },
  );

  test('skips claims, absence statements and non-ingredient sections', () {
    expect(
      titles(
        'No palm oil, sugar or salt. Ingredients: Rice flour, '
        'Sunflower oil. Allergen advice: May contain wheat flour, '
        'soy lecithin and salt.',
      ),
      ['Rice flour', 'Sunflower oil'],
    );
    for (final text in [
      'No palm oil and sugar',
      'Palm oil not used. Sugar not added. Salt (0%).',
      'May also contain milk, wheat flour and soy lecithin.',
      'Free from salt, sugar and palm oil',
      'Sugar-free, salt free, palm oil-free',
      'Without preservatives (202)',
      'No added sugar. Low salt. Made with rice bran oil.',
      'May contain traces of milk, wheat flour and soy lecithin.',
      'Nutrition facts: Sugar, Salt, Sodium 330 mg.',
      'Directions: Add water, sugar and salt.',
    ]) {
      expect(titles(text), isEmpty, reason: text);
    }
  });
}
