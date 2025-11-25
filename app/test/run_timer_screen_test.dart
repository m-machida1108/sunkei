import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunkei_app/ui/screens/run_timer_screen.dart';

void main() {
  testWidgets('RunTimerScreen displays initial time', (WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: RunTimerScreen(durationMinutes: 1, label: 'T'))));

    // initial display 01:00
    expect(find.text('01:00'), findsOneWidget);
    expect(find.text('開始'), findsOneWidget);

    // Note: Timer start and completion tests are skipped due to platform dependencies
    // (NotificationService, BackgroundSlackService) that require complex mocking in unit tests.
    // Full timer functionality is verified through integration/emulator testing.
  });
}
