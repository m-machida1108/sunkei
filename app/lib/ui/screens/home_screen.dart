import 'package:flutter/material.dart';
import 'create_timer_screen.dart';
import 'presets_screen.dart';
import 'run_timer_screen.dart';
import 'notification_settings_screen.dart';
import 'templates_screen.dart';
import 'sequences_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sunkei - Home')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('UI scaffold ready. Build screens under lib/ui/screens'),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CreateTimerScreen())),
              child: const Text('Create Timer Preset'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RunTimerScreen(durationMinutes: 1, label: 'Sample'))),
              child: const Text('Run Sample 1-min Timer'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PresetsScreen())),
              child: const Text('Presets'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationSettingsScreen())),
              child: const Text('Notification Settings'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TemplatesScreen())),
              child: const Text('Message Templates'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SequencesScreen())),
              child: const Text('Sequences'),
            ),
          ],
        ),
      ),
    );
  }
}
