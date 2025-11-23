import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunkei_app/ui/screens/run_timer_screen.dart';

void main() {
  testWidgets('RunTimerScreen starts, ticks and finishes', (WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: RunTimerScreen(durationMinutes: 1, label: 'T'))));

    // initial display 01:00
    expect(find.text('01:00'), findsOneWidget);

    // Start (日本語表示に合わせる)
    await tester.tap(find.text('開始'));
    await tester.pump();

    // advance 1 second
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:59'), findsOneWidget);

    // fast-forward to finish
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();

    // Expect a snackbar indicating timer finished (日本語)
    expect(find.textContaining('タイマーが終了しました'), findsWidgets);
  });
}
