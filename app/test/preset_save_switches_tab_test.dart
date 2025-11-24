import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunkei_app/ui/screens/home_screen.dart';

void main() {
  testWidgets('Saving a preset switches to the presets tab and shows the item', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaterialApp(home: HomeScreen())));

    // Ensure we are on create tab: find the minutes field.
    final minutesField = find.widgetWithText(TextFormField, '時間（分、1〜60）');
    expect(minutesField, findsOneWidget);

    // Enter data.
    await tester.enterText(minutesField, '5');
    final labelField = find.widgetWithText(TextFormField, 'ラベル（任意）');
    if (labelField.evaluate().isNotEmpty) {
      await tester.enterText(labelField, 'テストプリセット');
    }

    // Tap 保存 button.
    final saveButton = find.widgetWithText(ElevatedButton, '保存');
    expect(saveButton, findsOneWidget);
    await tester.tap(saveButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Should switch tab: look for AppBar title 'プリセット'.
    expect(find.text('プリセット'), findsOneWidget);

    // List should contain our label or fallback 'Preset'.
    expect(find.text('テストプリセット'), findsOneWidget);
  });
}
