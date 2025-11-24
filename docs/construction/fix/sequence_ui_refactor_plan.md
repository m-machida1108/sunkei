# シーケンスUI統合リファクタリング計画書

## 概要
タイマープリセット機能を廃止し、シーケンス機能のみに統合する。UIを「作る」タブでシーケンス作成、「計る」タブでシーケンス一覧・実行に再配置する。

## 背景
- 現状：タイマープリセット（単一タイマー）とシーケンス（複数ステップタイマー）が併存
- 問題：機能が重複しており、ユーザー体験が複雑
- 解決：シーケンス機能に統合（1ステップのシーケンス = 従来のプリセット相当）

## 要件確認
- [x] タイマープリセット機能を完全削除
- [x] 既存プリセットデータの移行は不要
- [x] 「作る」タブでシーケンス作成（EditSequenceScreenを使用）
- [x] 「計る」タブでシーケンス一覧表示（編集・削除・実行ボタン付き）
- [x] 設定タブからシーケンスメニュー項目を削除

---

## 修正対象ファイル

### 削除対象（8ファイル）
1. **app/lib/ui/screens/tabs/tab_create.dart**
   - タイマープリセット作成画面（CreateTimerScreen）
   - 理由：シーケンス作成に置き換え

2. **app/lib/ui/screens/tabs/tab_presets.dart**
   - プリセット一覧画面（PresetsScreen）
   - 理由：シーケンス一覧に置き換え

3. **app/lib/ui/screens/create_timer_screen.dart**
   - 重複ファイル（tab_create.dartと同内容と推測）
   - 理由：不要

4. **app/lib/ui/screens/presets_screen.dart**
   - 重複ファイル（tab_presets.dartと同内容と推測）
   - 理由：不要

5. **app/lib/ui/screens/sequences_screen.dart**
   - 重複ファイル（tabs/settings/sequences.dartと同内容と推測）
   - 理由：不要

6. **lib/mvp_priority/entities/timer_preset.dart**
   - TimerPresetエンティティ
   - 理由：シーケンス機能に統合

7. **lib/mvp_priority/repositories/timer_preset_repository.dart**
   - プリセットリポジトリ（存在する場合）
   - 理由：不要

8. **test関連ファイル**
   - プリセット関連のテストファイル（存在する場合）
   - 理由：削除対象機能のテスト

### 新規作成（2ファイル）
1. **app/lib/ui/screens/tabs/tab_create_sequence.dart**
   - シーケンス作成タブ画面
   - 内容：EditSequenceScreenをラップしたシンプルなウィジェット

2. **app/lib/ui/screens/tabs/tab_sequences.dart**
   - シーケンス一覧タブ画面
   - 内容：SequencesScreenから一覧表示部分を抽出（編集・削除・実行ボタン付き）

### 修正対象（4ファイル）
1. **app/lib/ui/screens/home_screen.dart**
   - 変更内容：
     - `tab_create.dart` → `tab_create_sequence.dart` に差し替え
     - `tab_presets.dart` → `tab_sequences.dart` に差し替え
     - 設定タブから「シーケンス」メニュー項目を削除
     - `_switchToPresets()` → `_switchToSequences()` にリネーム

2. **app/lib/ui/screens/tabs/settings/sequences.dart**
   - 変更内容：
     - `SequencesScreen` を削除（tab_sequences.dartに移動）
     - `EditSequenceScreen` はそのまま残す（作成・編集の共通画面として使用）

3. **app/lib/ui/services/domain_adapter.dart**
   - 変更内容：
     - プリセット関連メソッドを削除：
       - `listPresets()`
       - `addPreset()`
       - `updatePreset()`
       - `removePreset()`
       - `findPreset()`
     - TimerPresetリポジトリのインポートと変数を削除

4. **app/pubspec.yaml** / **pubspec.yaml**
   - 変更内容：
     - timer_preset.dart への依存を確認・削除（必要に応じて）

---

## 実装詳細

### Phase 1: 新規ファイル作成

#### 1.1 tab_create_sequence.dart
```dart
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
```

**補足**: `EditSequenceScreen`に`onSaved`コールバックを追加し、保存後に「計る」タブへ切り替え可能にする。

#### 1.2 tab_sequences.dart
```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../state/providers.dart';
import '../sequence_runner_screen.dart';
import '../tabs/settings/sequences.dart'; // EditSequenceScreen

/// 「計る」タブ：シーケンス一覧・実行画面
class SequencesTab extends ConsumerStatefulWidget {
  const SequencesTab({super.key});

  @override
  ConsumerState<SequencesTab> createState() => _SequencesTabState();
}

class _SequencesTabState extends ConsumerState<SequencesTab> {
  void _reload() => setState(() {});

  Future<void> _confirmDelete(String id, String label) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('削除確認'),
        content: Text('$label を削除しますか?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('削除'),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      final adapter = ref.read(domainAdapterProvider);
      adapter.removeSequence(id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('シーケンスを削除しました')),
      );
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final adapter = ref.read(domainAdapterProvider);
    final sequences = adapter.listSequences();

    return Scaffold(
      appBar: AppBar(title: const Text('シーケンス')),
      body: sequences.isEmpty
          ? const Center(child: Text('シーケンスがありません'))
          : ListView.builder(
              itemCount: sequences.length,
              itemBuilder: (ctx, i) {
                final seq = sequences[i];
                return ListTile(
                  title: Text(seq.label),
                  subtitle: Text('${seq.steps.length} ステップ'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.play_arrow),
                        onPressed: () {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => SequenceRunnerScreen(sequence: seq),
                          ));
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () async {
                          await Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => EditSequenceScreen(sequence: seq),
                          ));
                          _reload();
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () => _confirmDelete(seq.id, seq.label),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
```

### Phase 2: 既存ファイル修正

#### 2.1 home_screen.dart
変更点：
- インポート修正
- タブ画面の差し替え
- 設定画面からシーケンスメニュー削除
- コールバック名変更

```dart
// Before:
import 'tabs/tab_create.dart';
import 'tabs/tab_presets.dart';

late final List<Widget> _tabs = <Widget>[
  CreateTimerScreen(onPresetSaved: _switchToPresets),
  PresetsScreen(),
  _SettingsHost(),
];

void _switchToPresets() {
  setState(() => _currentIndex = 1);
}

// Settings内
ListTile(
  title: const Text('シーケンス'),
  leading: const Icon(Icons.list),
  onTap: () => Navigator.of(context).push(...),
),

// After:
import 'tabs/tab_create_sequence.dart';
import 'tabs/tab_sequences.dart';

late final List<Widget> _tabs = <Widget>[
  CreateSequenceTab(onSequenceSaved: _switchToSequences),
  const SequencesTab(),
  const _SettingsHost(),
];

void _switchToSequences() {
  setState(() => _currentIndex = 1);
}

// Settingsからシーケンスメニュー項目を削除
```

#### 2.2 sequences.dart (tabs/settings/)
変更点：
- `SequencesScreen` クラスを削除
- `EditSequenceScreen` に `onSaved` コールバックを追加
- 保存成功時のナビゲーション処理を調整

```dart
// Before:
class SequencesScreen extends ConsumerWidget {
  // ... 一覧画面の実装
}

class EditSequenceScreen extends ConsumerStatefulWidget {
  // ... 編集画面の実装（onSavedなし）
}

// After:
// SequencesScreenは削除

class EditSequenceScreen extends ConsumerStatefulWidget {
  final Sequence? sequence;
  final VoidCallback? onSaved; // 追加
  
  const EditSequenceScreen({super.key, this.sequence, this.onSaved});
  
  // ... 実装
  
  void _save() {
    // ... 保存処理
    if (success) {
      onSaved?.call(); // 追加
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    }
  }
}
```

#### 2.3 domain_adapter.dart
変更点：
- プリセット関連メソッド削除
- TimerPresetリポジトリ削除

```dart
// Before:
import 'package:sunkei/mvp_priority/repositories/timer_preset_repository.dart';

class DomainAdapter {
  final TimerPresetRepository _presetRepository;
  // ...
  
  List<TimerPreset> listPresets() => _presetRepository.list();
  void addPreset(TimerPreset preset) => _presetRepository.add(preset);
  // ... 他のプリセットメソッド
}

// After:
// TimerPresetリポジトリ関連をすべて削除
```

### Phase 3: ファイル削除

以下のファイルを削除：
1. `app/lib/ui/screens/tabs/tab_create.dart`
2. `app/lib/ui/screens/tabs/tab_presets.dart`
3. `app/lib/ui/screens/create_timer_screen.dart`
4. `app/lib/ui/screens/presets_screen.dart`
5. `app/lib/ui/screens/sequences_screen.dart`
6. `lib/mvp_priority/entities/timer_preset.dart`
7. `lib/mvp_priority/repositories/timer_preset_repository.dart` (存在する場合)
8. `app/test/preset_save_switches_tab_test.dart` (プリセット関連テスト)

### Phase 4: テスト修正・追加

#### 4.1 既存テストの修正
- プリセット関連テストを削除
- シーケンス関連テストで代替可能な範囲をカバー

#### 4.2 新規テスト追加
- `tab_create_sequence.dart` の動作確認
- `tab_sequences.dart` の一覧表示・操作確認

---

## 影響範囲分析

### UIフロー変更
**Before:**
```
[作る] タイマープリセット作成 → [計る] プリセット一覧
[設定] → シーケンス → シーケンス管理
```

**After:**
```
[作る] シーケンス作成 → [計る] シーケンス一覧（実行・編集・削除）
[設定] → (シーケンスメニュー削除)
```

### データモデル変更
- `TimerPreset` エンティティ削除
- `Sequence` のみ使用（1ステップ = 従来のプリセット相当）

### リポジトリ変更
- `TimerPresetRepository` 削除
- `SequenceRepository` のみ使用

---

## 実装順序

1. **Phase 1**: 新規ファイル作成（tab_create_sequence.dart, tab_sequences.dart）
2. **Phase 2**: 既存ファイル修正（sequences.dart, home_screen.dart, domain_adapter.dart）
3. **Phase 3**: 不要ファイル削除
4. **Phase 4**: テスト修正・実行・確認
5. **Phase 5**: 動作確認（エミュレータで全フロー確認）

---

## 確認事項

### 実装前確認
- [ ] EditSequenceScreenにonSavedコールバックを追加する必要性を確認
- [ ] domain_adapter.dartでプリセットリポジトリの依存関係を確認
- [ ] 削除対象ファイルの存在確認

### 実装後確認
- [ ] 「作る」タブでシーケンス作成可能
- [ ] 作成後「計る」タブに自動切り替え
- [ ] 「計る」タブでシーケンス一覧表示
- [ ] 一覧から実行・編集・削除が可能
- [ ] 設定タブにシーケンスメニューが無いこと
- [ ] 全テストが通過すること
- [ ] flutter analyzeでエラーが無いこと

---

## リスク・注意点

1. **既存データの扱い**
   - プリセットデータは移行せず削除される（要件通り）
   - ユーザーへの影響：既存プリセットは使用不可になる

2. **後方互換性**
   - TimerPresetエンティティ削除により、古いコードが参照している箇所でコンパイルエラー
   - 削除前に全参照箇所を特定して修正が必要

3. **テストカバレッジ**
   - プリセット関連テストを削除するため、カバレッジが一時的に低下
   - シーケンステストで補完すること

---

## 完了定義

- [ ] 全ての削除対象ファイルが削除されている
- [ ] 新規ファイルが作成され、正しく動作する
- [ ] home_screen.dartが新しいタブ構成で動作する
- [ ] 「作る」→「計る」のフローがスムーズに動作
- [ ] 全テストが通過（flutter test）
- [ ] 静的解析が通過（flutter analyze）
- [ ] エミュレータでE2Eフロー確認完了
- [ ] コミット・プッシュ完了

---

## 見積もり

- Phase 1: 新規ファイル作成 → 30分
- Phase 2: 既存ファイル修正 → 45分
- Phase 3: ファイル削除 → 15分
- Phase 4: テスト修正 → 30分
- Phase 5: 動作確認 → 30分

**合計**: 約2.5時間

---

## 付録: コード依存関係マップ

```
Before:
HomeScreen
├── tab_create.dart (CreateTimerScreen)
│   └── timer_preset.dart (TimerPreset)
│       └── domain_adapter.dart (addPreset)
│           └── timer_preset_repository.dart
├── tab_presets.dart (PresetsScreen)
│   └── timer_preset.dart (TimerPreset)
│       └── domain_adapter.dart (listPresets, removePreset)
└── settings/
    └── sequences.dart (SequencesScreen, EditSequenceScreen)
        └── sequence.dart (Sequence)
            └── domain_adapter.dart (sequence methods)

After:
HomeScreen
├── tab_create_sequence.dart (CreateSequenceTab)
│   └── settings/sequences.dart (EditSequenceScreen)
│       └── sequence.dart (Sequence)
│           └── domain_adapter.dart (sequence methods)
├── tab_sequences.dart (SequencesTab)
│   └── sequence.dart (Sequence)
│       └── domain_adapter.dart (listSequences, removeSequence)
└── settings/
    └── (シーケンスメニュー削除)
```

---

## 質問・懸念事項

なし（全ての要件が明確化されました）
