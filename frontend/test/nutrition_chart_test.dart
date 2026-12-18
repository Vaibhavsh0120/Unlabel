import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unlabel/core/models/nutrient_level.dart';
import 'package:unlabel/features/scanner/presentation/nutrition_chart.dart';
import 'package:unlabel/features/scanner/presentation/sugar_cubes.dart';
import 'package:unlabel/features/scanner/presentation/ingredient_guide.dart';
import 'package:unlabel/features/scanner/presentation/label_studio_layout.dart';

void main() {
  testWidgets(
    'cube graphic tracks only qualified total sugar on a known basis',
    (tester) async {
      Future<void> show(
        num? grams, {
        String basis = 'Per 100 g',
        String qualifier = 'exact',
        String nutrient = 'sugars',
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: NutritionChart(
                  basis: basis,
                  rows: [
                    {
                      'nutrient': nutrient,
                      'value': grams,
                      'unit': 'g',
                      'qualifier': qualifier,
                    },
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      final graphic = find.byKey(const Key('sugar-cube-graphic'));
      for (final grams in [2.0, 4.0, 12.0, 38.4]) {
        await show(grams, qualifier: 'approximate');
        final painter =
            tester.widget<CustomPaint>(graphic).painter as SugarCubePainter;
        expect(painter.count, closeTo(grams / 4, .0001));
        expect(painter.progress, 1);
        expect(
          tester.getTopLeft(graphic).dy,
          lessThan(tester.getTopLeft(find.text('Total sugars')).dy),
        );
      }
      expect(find.text('About 9.6 sugar cubes'), findsOneWidget);
      await show(0);
      expect(find.text('0 sugar cubes'), findsOneWidget);
      expect(graphic, findsNothing);
      await show(12, nutrient: 'added_sugars');
      expect(graphic, findsNothing);
      await show(12, qualifier: 'less_than');
      expect(graphic, findsNothing);
      await show(12, basis: 'Basis unknown');
      expect(graphic, findsNothing);
      await show(null);
      expect(find.byType(SugarCubes), findsNothing);
    },
  );

  test('UK 100 g and 100 ml concentration bands respect both boundaries', () {
    for (final entry in [
      ('fat', 3, 17.5, 1.5, 8.75),
      ('saturated_fat', 1.5, 5, .75, 2.5),
      ('sugars', 5, 22.5, 2.5, 11.25),
      ('salt', .3, 1.5, .3, .75),
      ('sodium', 120, 600, 120, 300),
    ]) {
      for (final liquid in [false, true]) {
        final low = liquid ? entry.$4 : entry.$2;
        final high = liquid ? entry.$5 : entry.$3;
        NutrientLevel? level(num x) => LevelReference.forAmount(
          id: entry.$1,
          amount: x,
          unit: entry.$1 == 'sodium' ? 'mg' : 'g',
          liquid: liquid,
        )?.level;
        expect(level(low), NutrientLevel.low, reason: entry.$1);
        expect(level(low + .01), NutrientLevel.medium);
        expect(level(high), NutrientLevel.medium);
        expect(level(high + .01), NutrientLevel.high);
      }
    }
  });

  testWidgets('levels use reported basis and bars share one scale', (
    tester,
  ) async {
    Widget chart(String basis, {bool showLevels = true}) => MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: NutritionChart(
            basis: basis,
            showLevels: showLevels,
            rows: [
              for (final row in [
                ('sugars', 5, 'g', 'exact'),
                ('protein', 10, 'g', 'exact'),
                ('sodium', 1000, 'mg', 'exact'),
                ('saturated_fat', 8.2, 'g', 'less_than_or_equal'),
                ('fat', 12.5, 'g', 'approximate'),
                ('salt', null, 'g', 'unknown'),
              ])
                {
                  'nutrient': row.$1,
                  'value': row.$2,
                  'unit': row.$3,
                  'qualifier': row.$4,
                },
            ],
          ),
        ),
      ),
    );
    await tester.pumpWidget(chart('Per 100 g · as sold'));
    expect(find.text('High'), findsOneWidget);
    expect(find.text('Medium'), findsOneWidget);
    expect(find.text('Low'), findsOneWidget);
    expect(find.text('≤ 8.2 g'), findsOneWidget);
    expect(find.byKey(const Key('bar-saturated_fat')), findsNothing);
    expect(find.byKey(const Key('bar-sodium')), findsNothing);
    expect(find.byKey(const Key('nutrition-salt')), findsNothing);
    expect(
      tester
          .widget<FractionallySizedBox>(find.byKey(const Key('bar-sugars')))
          .widthFactor,
      .2,
    );
    expect(
      tester
          .widget<FractionallySizedBox>(find.byKey(const Key('bar-protein')))
          .widthFactor,
      .4,
    );
    await tester.tap(find.text('How levels work'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2.500 g salt'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    for (final basis in ['Per serving (100 g)', 'Basis unknown', 'Per 100 g']) {
      await tester.pumpWidget(chart(basis, showLevels: basis != 'Per 100 g'));
      expect(find.text('High'), findsNothing);
      expect(find.text('How levels work'), findsNothing);
    }
  });

  testWidgets(
    'ingredient highlights disclose original noodle and seasoning text',
    (tester) async {
      const text =
          "Noodles: Refined wheat flour (Maida), Palm oil, Iodized salt, Wheat gluten, Thickeners (508 & 412). Masala 'Tastemaker: Mixed Spices (26.2%), Sugar, Acidity regulator (330).";
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: IngredientGuide(text)),
          ),
        ),
      );
      expect(find.text('Palm oil'), findsOneWidget);
      expect(find.text('Guar gum (INS 412)'), findsOneWidget);
      await tester.tap(find.text('Read full ingredient list'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Mixed Spices', findRichText: true),
        findsWidgets,
      );
    },
  );

  testWidgets(
    'wide reports fill the shortest column before the tall ingredient card ends',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LabelStudioLayout(
              header: const SizedBox.shrink(),
              blocks: [
                for (final pair in [
                  (StudioSection.nutrition, 230.0),
                  (StudioSection.ingredients, 490.0),
                  (StudioSection.overview, 100.0),
                  (StudioSection.sources, 120.0),
                ])
                  StudioBlock(pair.$1, pair.$1.name, [
                    SizedBox(height: pair.$2, key: ValueKey(pair.$1)),
                  ]),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Rect bounds(StudioSection section) =>
          tester.getRect(find.byKey(ValueKey(section)));
      expect(
        bounds(StudioSection.sources).left,
        bounds(StudioSection.overview).left,
      );
      expect(
        bounds(StudioSection.sources).bottom,
        lessThan(bounds(StudioSection.ingredients).bottom),
      );
      expect(
        bounds(StudioSection.sources).top,
        greaterThan(bounds(StudioSection.overview).bottom),
      );
    },
  );
}
