# データ永続化修正計画書

## 問題の概要

アプリをkillすると、保存した内容（シーケンス、メッセージテンプレート、Slack WebhookURL）が失われる。

## 根本原因

1. **SecureStore**: `InMemorySecureStore`を使用しているため、メモリ上にのみデータが保存され、アプリ終了時に消失
2. **Templates**: `TemplatesNotifier`がメモリ上の状態のみを保持し、永続化していない
3. **Sequences**: `sequencesProvider`がハードコードされた固定リストを返すのみで、ユーザーが作成したシーケンスを保存していない

## 修正方針

### 1. SecureStore実装の切り替え
- `InMemorySecureStore`から`flutter_secure_storage`を使用した永続化実装に変更
- Slack Webhook URLなどの機密情報を安全に保存

### 2. Templates永続化
- `TemplatesNotifier`にSharedPreferencesを使った永続化機能を追加
- アプリ起動時にSharedPreferencesから読み込み
- テンプレート変更時に自動保存

### 3. Sequences永続化
- ユーザーが作成したシーケンスをSharedPreferencesに保存
- `StateNotifierProvider`に変更して動的な追加/編集/削除に対応
- アプリ起動時に保存済みシーケンスを読み込み

## 実装詳細

### Phase 1: flutter_secure_storage統合

**ファイル**: `lib/mvp_priority/storage/secure_store.dart`

```dart
class FlutterSecureStoreAdapter implements SecureStore {
  final FlutterSecureStorage _storage;
  
  FlutterSecureStoreAdapter(this._storage);
  
  @override
  Future<void> write(String key, String value) async {
    await _storage.write(key: key, value: value);
  }
  
  @override
  Future<String?> read(String key) async {
    return await _storage.read(key: key);
  }
  
  @override
  Future<void> delete(String key) async {
    await _storage.delete(key: key);
  }
}
```

**ファイル**: `app/lib/ui/state/providers.dart`

```dart
final secureStoreProvider = Provider<SecureStore>((_) {
  final storage = const FlutterSecureStorage();
  return FlutterSecureStoreAdapter(storage);
});
```

### Phase 2: Templates永続化

**ファイル**: `app/lib/ui/state/templates_notifier.dart`

```dart
class TemplatesNotifier extends StateNotifier<List<MessageTemplate>> {
  static const _key = 'message_templates';
  
  TemplatesNotifier(): super([]) {
    _loadTemplates();
  }
  
  Future<void> _loadTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_key);
    if (json != null) {
      try {
        final list = jsonDecode(json) as List;
        state = list.map((e) => MessageTemplate.fromJson(e)).toList();
      } catch (e) {
        // Failed to load, keep empty
      }
    }
  }
  
  Future<void> _saveTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode(state.map((t) => t.toJson()).toList());
    await prefs.setString(_key, json);
  }
  
  void addTemplate(MessageTemplate t) {
    state = [...state, t];
    _saveTemplates();
  }
  
  void updateTemplate(String id, String template) {
    state = state.map((t) => t.id == id ? MessageTemplate(id: id, template: template) : t).toList();
    _saveTemplates();
  }
  
  void removeTemplate(String id) {
    state = state.where((t) => t.id != id).toList();
    _saveTemplates();
  }
}
```

**ファイル**: `lib/mvp_priority/notification/message_template.dart`

```dart
// toJson/fromJsonメソッドを追加
class MessageTemplate {
  final String id;
  final String template;
  
  MessageTemplate({required this.id, required this.template});
  
  Map<String, dynamic> toJson() => {'id': id, 'template': template};
  
  factory MessageTemplate.fromJson(Map<String, dynamic> json) {
    return MessageTemplate(
      id: json['id'] as String,
      template: json['template'] as String,
    );
  }
  
  String render(Map<String, dynamic> vars) {
    String result = template;
    vars.forEach((key, value) {
      result = result.replaceAll('{{$key}}', value.toString());
    });
    return result;
  }
}
```

### Phase 3: Sequences永続化

**ファイル**: `app/lib/ui/state/sequences_notifier.dart` (新規作成)

```dart
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunkei/mvp_priority/entities/sequence.dart';

class SequencesNotifier extends StateNotifier<List<Sequence>> {
  static const _key = 'user_sequences';
  
  SequencesNotifier(): super([]) {
    _loadSequences();
  }
  
  Future<void> _loadSequences() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_key);
    if (json != null) {
      try {
        final list = jsonDecode(json) as List;
        state = list.map((e) => Sequence.fromJson(e)).toList();
      } catch (e) {
        // Failed to load, use defaults
        state = _defaultSequences();
      }
    } else {
      state = _defaultSequences();
    }
  }
  
  List<Sequence> _defaultSequences() => [
    Sequence(
      id: 'seq_pomodoro',
      label: 'Pomodoro (25/5)',
      steps: [
        SequenceStep(type: 'work', durationMinutes: 25),
        SequenceStep(type: 'break', durationMinutes: 5),
      ],
    ),
    Sequence(
      id: 'seq_focus',
      label: 'Focus Long (50/10)',
      steps: [
        SequenceStep(type: 'work', durationMinutes: 50),
        SequenceStep(type: 'break', durationMinutes: 10),
      ],
    ),
  ];
  
  Future<void> _saveSequences() async {
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode(state.map((s) => s.toJson()).toList());
    await prefs.setString(_key, json);
  }
  
  void addSequence(Sequence sequence) {
    state = [...state, sequence];
    _saveSequences();
  }
  
  void updateSequence(Sequence sequence) {
    state = state.map((s) => s.id == sequence.id ? sequence : s).toList();
    _saveSequences();
  }
  
  void removeSequence(String id) {
    state = state.where((s) => s.id != id).toList();
    _saveSequences();
  }
}
```

**ファイル**: `lib/mvp_priority/entities/sequence.dart`

```dart
// toJson/fromJsonメソッドを追加
class Sequence {
  final String id;
  String label;
  List<SequenceStep> steps;
  int currentIndex;
  
  Sequence({
    required this.id,
    required this.label,
    required this.steps,
    this.currentIndex = 0,
  });
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'steps': steps.map((s) => s.toJson()).toList(),
  };
  
  factory Sequence.fromJson(Map<String, dynamic> json) {
    return Sequence(
      id: json['id'] as String,
      label: json['label'] as String,
      steps: (json['steps'] as List)
          .map((s) => SequenceStep.fromJson(s))
          .toList(),
    );
  }
  
  // ...existing methods...
}

class SequenceStep {
  final String type;
  final int durationMinutes;
  final String? label;
  final String? messageTemplateId;
  
  SequenceStep({
    required this.type,
    required this.durationMinutes,
    this.label,
    this.messageTemplateId,
  });
  
  Map<String, dynamic> toJson() => {
    'type': type,
    'durationMinutes': durationMinutes,
    if (label != null) 'label': label,
    if (messageTemplateId != null) 'messageTemplateId': messageTemplateId,
  };
  
  factory SequenceStep.fromJson(Map<String, dynamic> json) {
    return SequenceStep(
      type: json['type'] as String,
      durationMinutes: json['durationMinutes'] as int,
      label: json['label'] as String?,
      messageTemplateId: json['messageTemplateId'] as String?,
    );
  }
}
```

**ファイル**: `app/lib/ui/state/providers.dart`

```dart
// sequencesProviderを変更
final sequencesProvider = StateNotifierProvider<SequencesNotifier, List<Sequence>>(
  (ref) => SequencesNotifier()
);
```

## 依存関係

### 追加パッケージ

**ファイル**: `pubspec.yaml`

```yaml
dependencies:
  flutter_secure_storage: ^9.2.2
```

## テスト計画

1. **Unit Tests**:
   - `FlutterSecureStoreAdapter`の読み書きテスト
   - `TemplatesNotifier`の永続化テスト
   - `SequencesNotifier`の永続化テスト
   - JSON serialization/deserializationテスト

2. **Integration Tests**:
   - アプリ起動 → データ入力 → アプリkill → 再起動 → データ確認
   - 各画面でのデータ保存/読み込み動作確認

## 実装順序

1. MessageTemplateとSequenceにtoJson/fromJsonメソッド追加
2. FlutterSecureStoreAdapterを実装
3. TemplatesNotifierに永続化機能を追加
4. SequencesNotifierを作成して永続化機能を実装
5. providersで新しい実装に切り替え
6. 既存画面での動作確認
7. テストコードの更新

## リスク

- **既存データ**: 初回実装時はデータがないため、デフォルト値で初期化される（問題なし）
- **マイグレーション**: 今後データ構造変更時にマイグレーション処理が必要になる可能性
- **セキュリティ**: flutter_secure_storageはプラットフォーム依存の暗号化を使用（Android: Keystore、iOS: Keychain）

## 完了条件

- [ ] すべての変更がコンパイルエラーなく完了
- [ ] 全テストが通過
- [ ] アプリkill後もデータが保持されることを実機で確認
- [ ] Slack Webhook URL、メッセージテンプレート、シーケンスが永続化されている
