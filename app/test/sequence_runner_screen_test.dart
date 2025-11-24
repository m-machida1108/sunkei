import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunkei_app/ui/screens/sequence_runner_screen.dart';
import 'package:sunkei/mvp_priority/entities/sequence.dart';

void main() {
  testWidgets('SequenceRunner runs two steps and finishes', (WidgetTester tester) async {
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

    // Start and fast-forward first step (日本語ボタン)
    await tester.tap(find.text('開始'));
    await tester.pump();
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();

    // Should proceed to step 2 (日本語)
    expect(find.textContaining('ステップ 2'), findsOneWidget);

    // Fast-forward step 2
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();

    // Sequence finished should show a snackbar (日本語)
    expect(find.textContaining('シーケンスが終了しました'), findsWidgets);
  });
}
