// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cooking_calendar/calendar_app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('plans a recipe and records it as cooked', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const CookingCalendarApp());
    await tester.pumpAndSettle();

    expect(find.text('Cooking Calendar'), findsOneWidget);
    await tester.tap(find.text('Add meal'));
    await tester.pumpAndSettle();
    final spaghettiOption = find.byKey(const ValueKey('picker-spaghetti'));
    await tester.ensureVisible(spaghettiOption);
    await tester.pumpAndSettle();
    await tester.tap(spaghettiOption);
    await tester.pumpAndSettle();

    expect(find.text('1 meal planned'), findsOneWidget);
    final markAsCooked = find.text('Mark as cooked');
    expect(markAsCooked, findsOneWidget);
    await tester.tap(markAsCooked);
    await tester.pumpAndSettle();

    expect(find.textContaining('Cooked today'), findsWidgets);
    expect(find.text('Cooked'), findsOneWidget);
  });

  testWidgets('defaults to week view and can switch to month view', (
    tester,
  ) async {
    await tester.pumpWidget(const CookingCalendarApp());
    await tester.pumpAndSettle();

    final localizations = MaterialLocalizations.of(
      tester.element(find.byTooltip('Calendar view: Week')),
    );
    final now = DateTime.now();
    final nextWeek = DateTime(now.year, now.month, now.day + 7);
    expect(find.text('Meals that fit.'), findsOneWidget);
    expect(find.byKey(const ValueKey('month-calendar')), findsNothing);
    expect(find.byTooltip('Next week'), findsOneWidget);

    await tester.tap(find.byTooltip('Next week'));
    await tester.pumpAndSettle();
    expect(find.text(localizations.formatFullDate(nextWeek)), findsOneWidget);

    await tester.tap(find.byTooltip('Calendar view: Week'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Month view'));
    await tester.pumpAndSettle();

    final calendar = find.byKey(const ValueKey('month-calendar'));
    expect(calendar, findsOneWidget);
    expect(
      find.descendant(of: calendar, matching: find.byType(InkWell)),
      findsNWidgets(42),
    );
    expect(find.text('Add any recipes to this day.'), findsOneWidget);
    expect(find.byIcon(Icons.add_circle_outline), findsNothing);

    final nextMonth = DateTime(nextWeek.year, nextWeek.month + 1);
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text(localizations.formatMonthYear(nextMonth)), findsOneWidget);
  });

  testWidgets('adds a recipe to the selected day from the library', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const CookingCalendarApp());
    await tester.pumpAndSettle();

    final addToDay = find.byKey(const ValueKey('add-to-day-spaghetti'));
    expect(addToDay, findsOneWidget);
    await tester.ensureVisible(addToDay);
    await tester.tap(addToDay);
    await tester.pumpAndSettle();

    expect(
      find.text('Spaghetti & meatballs added to this day.'),
      findsOneWidget,
    );
    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getString('cookingCalendarData'),
      contains('"recipeId":"spaghetti"'),
    );
  });

  testWidgets('uses the same scale for equal active and total times', (
    tester,
  ) async {
    Recipe recipe(String id, int minutes) => Recipe(
      id: id,
      name: id,
      category: 'Salad',
      description: '',
      icon: Icons.eco_outlined,
      color: const Color(0xFF658B55),
      servings: 2,
      prepMinutes: minutes,
      cookMinutes: 0,
      restMinutes: 0,
      costPerServing: 1,
      ease: 1,
      ingredients: const [],
      steps: const [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              TimeGauge(recipe: recipe('spaghetti', 45)),
              TimeGauge(recipe: recipe('caesar', 15)),
            ],
          ),
        ),
      ),
    );

    final bars = tester
        .widgetList<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        )
        .toList();
    expect(bars, hasLength(4));
    expect(bars[0].value, bars[1].value);
    expect(bars[2].value, bars[3].value);
    expect(bars[0].value, closeTo(3 * bars[2].value!, 0.0001));
  });

  testWidgets('allows multiple recipes on the same day', (tester) async {
    await tester.pumpWidget(const CookingCalendarApp());
    await tester.pumpAndSettle();

    final addMeal = find.text('Add meal');
    await tester.ensureVisible(addMeal);
    await tester.tap(addMeal);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('picker-shrimp-cocktail')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(addMeal);
    await tester.tap(addMeal);
    await tester.pumpAndSettle();
    final jelloOption = find.byKey(const ValueKey('picker-jello'));
    await tester.ensureVisible(jelloOption);
    await tester.pumpAndSettle();
    await tester.tap(jelloOption);
    await tester.pumpAndSettle();

    expect(find.text('2 meals planned'), findsOneWidget);
    expect(find.text('Shrimp cocktail'), findsOneWidget);
    expect(find.text('Jello'), findsOneWidget);
  });

  testWidgets('minimizes and expands recipe detail sections', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const CookingCalendarApp());
    await tester.pumpAndSettle();
    final caesarRecipe = find.text('Caesar salad');
    await tester.ensureVisible(caesarRecipe);
    await tester.tap(caesarRecipe);
    await tester.pumpAndSettle();

    expect(find.textContaining('Cook 0 min'), findsNothing);
    expect(find.textContaining('Rest 0 min'), findsNothing);

    final ingredient = find.text('1 large romaine heart');
    final ingredientToggle = find.byKey(const ValueKey('toggle-ingredients'));
    await tester.ensureVisible(ingredientToggle);
    expect(ingredient, findsOneWidget);
    await tester.tap(ingredientToggle);
    await tester.pumpAndSettle();
    expect(ingredient, findsNothing);

    final firstStep = find.text('Wash, dry and chop the romaine.');
    final methodToggle = find.byKey(const ValueKey('toggle-method'));
    await tester.ensureVisible(methodToggle);
    expect(firstStep, findsOneWidget);
    await tester.tap(methodToggle);
    await tester.pumpAndSettle();
    expect(firstStep, findsNothing);

    await tester.tap(methodToggle);
    await tester.pumpAndSettle();
    expect(firstStep, findsOneWidget);
    await tester.ensureVisible(ingredientToggle);
    await tester.tap(ingredientToggle);
    await tester.pumpAndSettle();
    expect(ingredient, findsOneWidget);
  });

  testWidgets('keeps the last method step above the bottom system inset', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewPadding);

    await tester.pumpWidget(const CookingCalendarApp());
    await tester.pumpAndSettle();
    final shrimpRecipe = find.text('Shrimp cocktail');
    await tester.ensureVisible(shrimpRecipe);
    await tester.tap(shrimpRecipe);
    await tester.pumpAndSettle();

    final lastStep = find.text(
      'Serve the chilled shrimp around a bowl of cocktail sauce with lemon wedges.',
    );
    await tester.ensureVisible(lastStep);
    await tester.pumpAndSettle();

    expect(
      tester.getRect(lastStep).bottom,
      lessThanOrEqualTo(
        tester.view.physicalSize.height - tester.view.viewPadding.bottom,
      ),
    );
  });

  testWidgets('filters the recipe library by course', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const CookingCalendarApp());
    await tester.pumpAndSettle();

    final filterMenu = find.byKey(const ValueKey('library-filter-menu'));
    await tester.ensureVisible(filterMenu);
    await tester.tap(filterMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Most to least'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widgetList<RecipeTile>(find.byType(RecipeTile))
          .map((tile) => tile.recipe.id),
      ['shrimp-cocktail', 'spaghetti', 'caesar', 'jello'],
    );

    await tester.ensureVisible(filterMenu);
    await tester.tap(filterMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appetizer').last);
    await tester.pumpAndSettle();

    expect(find.text('1 of 4 recipes'), findsOneWidget);

    await tester.ensureVisible(filterMenu);
    await tester.tap(filterMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seafood'));
    await tester.pumpAndSettle();

    expect(find.text('1 of 4 recipes'), findsOneWidget);
    expect(find.text('Shrimp cocktail'), findsOneWidget);
  });

  testWidgets('edits and persists a built-in recipe', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const CookingCalendarApp());
    await tester.pumpAndSettle();

    final editButton = find.byTooltip('Edit recipe: Jello');
    await tester.ensureVisible(editButton);
    await tester.tap(editButton);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('recipe-name-field')),
      'Fruit gelatin',
    );
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.text('Fruit gelatin'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const CookingCalendarApp());
    await tester.pumpAndSettle();
    expect(find.text('Fruit gelatin'), findsOneWidget);

    final recipeName = find.text('Fruit gelatin');
    await tester.ensureVisible(recipeName);
    await tester.tap(recipeName);
    await tester.pumpAndSettle();
    expect(find.text('Edit recipe'), findsOneWidget);
  });

  testWidgets('creates a tagged custom recipe in the library', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const CookingCalendarApp());
    await tester.pumpAndSettle();
    Future<void> fill(Finder finder, String value) async {
      if (finder.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          finder,
          250,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('recipe-editor-list')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
      } else {
        await tester.ensureVisible(finder);
      }
      await tester.enterText(finder, value);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    final newRecipeButton = find.byKey(const ValueKey('new-recipe'));
    await tester.ensureVisible(newRecipeButton);
    await tester.tap(newRecipeButton);
    await tester.pumpAndSettle();

    await fill(
      find.byKey(const ValueKey('recipe-name-field')),
      'Pan con tomate',
    );
    await fill(find.byKey(const ValueKey('recipe-price-field')), '1.25');
    await fill(find.byKey(const ValueKey('recipe-prep-min-field')), '10');
    await fill(find.byKey(const ValueKey('recipe-cook-min-field')), '5');
    await fill(
      find.byKey(const ValueKey('recipe-ingredients-field')),
      'Bread\nTomatoes',
    );
    await fill(
      find.byKey(const ValueKey('recipe-steps-field')),
      'Toast bread\nRub with tomato',
    );
    await fill(find.byKey(const ValueKey('recipe-tag-field')), 'Spanish');
    await tester.tap(find.byTooltip('Add tag'));
    await tester.pumpAndSettle();

    final saveButton = find.text('Save recipe');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Pan con tomate'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const CookingCalendarApp());
    await tester.pumpAndSettle();
    expect(find.text('Pan con tomate'), findsOneWidget);

    final editButton = find.byTooltip('Edit recipe: Pan con tomate');
    await tester.ensureVisible(editButton);
    await tester.tap(editButton);
    await tester.pumpAndSettle();
    await fill(
      find.byKey(const ValueKey('recipe-name-field')),
      'Pan con tomato',
    );
    final saveChanges = find.text('Save changes');
    await tester.ensureVisible(saveChanges);
    await tester.tap(saveChanges);
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const CookingCalendarApp());
    await tester.pumpAndSettle();
    expect(find.text('Pan con tomato'), findsOneWidget);
    expect(find.text('Pan con tomate'), findsNothing);

    final filterMenu = find.byKey(const ValueKey('library-filter-menu'));
    await tester.ensureVisible(filterMenu);
    await tester.tap(filterMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spanish').last);
    await tester.pumpAndSettle();
    expect(find.text('1 of 5 recipes'), findsOneWidget);
  });
}
