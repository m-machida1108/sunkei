import 'package:flutter_test/flutter_test.dart';
import 'package:sunkei_app/ui/screens/tabs/settings/notification_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// We indirectly test the private validation by pumping the widget and using the Form validator.
void main() {
  testWidgets('Slack webhook validation rejects empty and accepts valid URL', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaterialApp(home: NotificationSettingsScreen())));

    // Enable Slack toggle.
    final slackToggleFinder = find.widgetWithText(SwitchListTile, 'Slack通知を有効にする');
    expect(slackToggleFinder, findsOneWidget);
    await tester.tap(slackToggleFinder);
    await tester.pumpAndSettle();

    final fieldFinder = find.widgetWithText(TextFormField, 'Slack Webhook URL');
    expect(fieldFinder, findsOneWidget);

    // Enter invalid (empty) then try to save.
    await tester.enterText(fieldFinder, '');
    final saveButton = find.widgetWithText(ElevatedButton, '保存');
    await tester.tap(saveButton);
    await tester.pump();
    // Expect validation error text present.
    expect(find.text('有効な URL (http/https) を入力してください'), findsOneWidget);

    // Enter valid URL.
    await tester.enterText(fieldFinder, 'https://example.com/hook');
    await tester.tap(saveButton);
    await tester.pump();

    // Error should disappear.
    expect(find.text('有効な URL (http/https) を入力してください'), findsNothing);
  });
}
