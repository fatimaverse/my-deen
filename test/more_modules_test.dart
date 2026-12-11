import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_deen/main.dart';
import 'package:my_deen/services/hijri_date.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Umm al-Qura Ramadan date honors the day adjustment', () {
    final reference = DateTime.utc(2025, 3, 1);
    expect(formatHijriDate(reference), '1 Ramadan 1446 AH');
    expect(formatHijriDate(reference, adjustment: 1), '2 Ramadan 1446 AH');
    expect(formatHijriDate(DateTime.utc(1800)), isNull);
  });

  testWidgets('Duas favorites and Dhikr persist on a phone-width layout', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MyDeenApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Duas'));
    await tester.pumpAndSettle();
    expect(find.text('Supplications from the Quran'), findsOneWidget);
    await tester.tap(find.byTooltip('Add favorite').first.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favorites'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove favorite'), findsOneWidget);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dhikr'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Count'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dhikr'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('dua_favorites_v1'), hasLength(1));
    expect(prefs.getInt('dhikr_count_v1'), 1);
    expect(tester.takeException(), isNull);
  });
}
