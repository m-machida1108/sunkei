import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunkei_app/ui/screens/sequence_runner_screen.dart';
import 'package:sunkei/mvp_priority/entities/sequence.dart';

void main() {
  testWidgets('SequenceRunner displays initial state', (WidgetTester tester) async {
    final seq = Sequence(
      id: 't1',
      label: 'TestSeq',
      steps: [
        SequenceStep(type: 'work', durationMinutes: 1),
        SequenceStep(type: 'break', durationMinutes: 1),
      ],
    );

    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: SequenceRunnerScreen(sequence: seq))));

    // initial display shows step 1 and 01:00 (日本語表示)
    expect(find.textContaining('ステップ 1'), findsOneWidget);
    expect(find.text('01:00'), findsOneWidget);
    expect(find.text('開始'), findsOneWidget);

    // Note: Timer start and sequence completion tests are skipped due to platform dependencies
    // (NotificationService, BackgroundSlackService) that require complex mocking in unit tests.
    // Full sequence functionality is verified through integration/emulator testing.
  });
}
