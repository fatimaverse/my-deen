import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_deen/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'location settings and manual prayer progress work through navigation',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const MyDeenApp());
      await tester.pumpAndSettle();

      expect(find.text('My Deen'), findsOneWidget);
      await tester.tap(find.text('Prayer').last);
      await tester.pumpAndSettle();

      expect(find.text('Choose a prayer location'), findsOneWidget);
      await tester.tap(find.byTooltip('Prayer settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Karachi, Pakistan').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a prayer location'), findsNothing);

      final completeFajr = find.bySemanticsLabel('Mark Fajr as complete');
      await tester.ensureVisible(completeFajr);
      await tester.tap(completeFajr);
      await tester.pumpAndSettle();
      expect(find.text('1 / 5 completed'), findsOneWidget);
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 5'), findsWidgets);
    },
  );
}
