import 'package:flutter/material.dart';
import 'tabs/tab_create_sequence.dart';
import 'tabs/tab_sequences.dart';
// 'run_timer_screen.dart' is not referenced directly from this file.
import 'tabs/settings/notification_settings.dart';
import 'tabs/settings/templates.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  late final List<Widget> _tabs = <Widget>[
    CreateSequenceTab(onSequenceSaved: _switchToSequences),
    const SequencesTab(),
    const _SettingsHost(),
  ];

  void _switchToSequences() {
    setState(() => _currentIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sunkei')),
      body: _tabs[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.add), label: '作る'),
          BottomNavigationBarItem(icon: Icon(Icons.timer), label: '計る'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: '設定'),
        ],
      ),
    );
  }
}

class _SettingsHost extends StatelessWidget {
  const _SettingsHost();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          title: const Text('通知設定'),
          leading: const Icon(Icons.notifications),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationSettingsScreen())),
        ),
        ListTile(
          title: const Text('メッセージテンプレート'),
          leading: const Icon(Icons.message),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TemplatesScreen())),
        ),
      ],
    );
  }
}
