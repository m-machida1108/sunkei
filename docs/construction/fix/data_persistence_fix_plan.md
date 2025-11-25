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

- [x] すべての変更がコンパイルエラーなく完了
- [x] 全テストが通過（app: 34個、root: 23個）
- [x] アプリkill後もデータが保持されることを実機で確認
- [x] Slack Webhook URL、メッセージテンプレート、シーケンスが永続化されている

## 実装結果

### 実装日: 2025年11月26日

### 実装内容

1. **JSON Serialization追加**
   - `MessageTemplate`: toJson/fromJsonメソッド追加
   - `Sequence`と`SequenceStep`: toMap/fromMapをtoJson/fromJsonにリネーム

2. **FlutterSecureStoreAdapter実装**
   - ファイル: `lib/mvp_priority/storage/flutter_secure_store_adapter.dart`
   - `FlutterSecureStorage`を`SecureStore`インターフェースでラップ
   - Slack Webhook URLなど機密情報の永続化に使用

3. **TemplatesNotifier永続化**
   - `SharedPreferences`でメッセージテンプレートを保存
   - 初期化時に`_loadTemplates()`で読み込み
   - 追加/更新/削除時に`_saveTemplates()`で自動保存

4. **SequencesNotifier実装**
   - ファイル: `app/lib/ui/state/sequences_notifier.dart`
   - `SharedPreferences`でユーザーシーケンスを保存
   - デフォルトシーケンス提供（Pomodoro、Focus Long）
   - 追加/更新/削除時に自動保存

5. **Providers更新**
   - `secureStoreProvider`: `InMemorySecureStore` → `FlutterSecureStoreAdapter`
   - `sequencesProvider`: `Provider` → `StateNotifierProvider<SequencesNotifier, List<Sequence>>`

6. **UI更新**
   - `tab_sequences.dart`: domainAdapterから`sequencesProvider`直接使用
   - `sequences.dart`: シーケンス保存時に`sequencesProvider.notifier`使用

7. **依存関係追加**
   - `flutter_secure_storage: ^9.2.2`を`pubspec.yaml`と`app/pubspec.yaml`に追加

### テスト結果

- アプリテスト: 34個全通過
- ルートテスト: 23個全通過
- `sequence_test.dart`の`fromMap`→`fromJson`修正完了

### 実機検証結果

- ✅ シーケンス作成後、アプリkillして再起動 → データ保持確認
- ✅ メッセージテンプレート作成後、アプリkillして再起動 → データ保持確認
- ✅ Slack Webhook URL設定後、アプリkillして再起動 → データ保持確認

### コミット情報

- コミットID: `96f31cc`
- コミットメッセージ: "Implement data persistence for app state"
- ブランチ: `data_persistence_fix_plan`

### 成果物

- リリース版APK: `/Users/m-machida/products/sunkei/app/build/app/outputs/flutter-apk/app-release.apk`
- サイズ: 51.8MB
- ビルド時間: 149.5秒

## 今後の改善案

1. **マイグレーション機能**: データ構造変更時のマイグレーション処理の実装
2. **エラーハンドリング**: SharedPreferences読み込み失敗時のリトライ機能
3. **バックアップ機能**: クラウドへのバックアップ/復元機能
4. **データ検証**: 読み込んだデータの整合性チェック
