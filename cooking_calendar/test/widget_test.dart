// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cooking_calendar/calendar_app.dart';

void main() {
  testWidgets('plans a recipe and records it as cooked', (tester) async {
    await tester.pumpWidget(const CookingCalendarApp());

    expect(find.text('Cooking Calendar'), findsOneWidget);
    await tester.tap(find.text('Choose a recipe'));
    await tester.pumpAndSettle();
    final spaghettiOption = find.byKey(const ValueKey('picker-spaghetti'));
    await tester.ensureVisible(spaghettiOption);
    await tester.pumpAndSettle();
    await tester.tap(spaghettiOption);
    await tester.pumpAndSettle();

    expect(find.text('Meal planned'), findsOneWidget);
    expect(find.text('Mark as cooked'), findsOneWidget);
    await tester.tap(find.text('Mark as cooked'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Cooked today'), findsWidgets);
    expect(find.text('Cooked'), findsOneWidget);
  });
}
