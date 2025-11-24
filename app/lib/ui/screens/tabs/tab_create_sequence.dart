import 'package:flutter/material.dart';
import '../tabs/settings/sequences.dart';

/// 「作る」タブ：シーケンス作成画面
class CreateSequenceTab extends StatelessWidget {
  final VoidCallback? onSequenceSaved;
  
  const CreateSequenceTab({super.key, this.onSequenceSaved});

  @override
  Widget build(BuildContext context) {
    return EditSequenceScreen(
      onSaved: onSequenceSaved,
    );
  }
}
