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
    expect(find.text('Mark as cooked'), findsOneWidget);
    await tester.tap(find.text('Mark as cooked'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Cooked today'), findsWidgets);
    expect(find.text('Cooked'), findsOneWidget);
  });

  testWidgets('allows multiple recipes on the same day', (tester) async {
    await tester.pumpWidget(const CookingCalendarApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add meal'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('picker-shrimp-cocktail')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add meal'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('picker-jello')));
    await tester.pumpAndSettle();

    expect(find.text('2 meals planned'), findsOneWidget);
    expect(find.text('Shrimp cocktail'), findsOneWidget);
    expect(find.text('Jello'), findsOneWidget);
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
