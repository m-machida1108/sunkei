# mvp_priority ドメインモジュール

このディレクトリは `mvp_priority` ドメインの非常にシンプルな実装を含みます。目的はドメイン概念（Timer/TimerPreset/Notification 等）を小さな単位で表現し、ユニットテストで振る舞いを検証できるようにすることです。

前提
- 言語: Dart
- 永続化: 当面はインメモリ実装（`TimerCollection` は内部で `List<TimerPreset>` を保持）

主要ファイル
- `entities/timer.dart` — `Timer` エンティティ（状態遷移、`tick` 等）
- `entities/timer_preset.dart` — `TimerPreset`（保存用プリセット、バリデーション）
- `repositories/timer_collection.dart` — `TimerCollection` 抽象と `InMemoryTimerCollection` 実装
- `notification/` — `NotificationSetting`, `MessageTemplate`, `SlackWebhook`, `NotificationService` 抽象、簡易 `SlackNotifier`/`LocalNotifier`
- `orchestrator/notification_coordinator.dart` — `NotificationCoordinator`（設定に応じて通知を発行）

テストの実行方法
1. 依存取得
```bash
dart pub get
```
2. 全テスト実行
```bash
dart test --reporter expanded
```

設計上の注意
- 各クラスは「1 クラス 1 ファイル」を原則としています。
- 永続化はインターフェースを通じて差し替え可能に設計しています。将来的に SQLite やセキュアストレージに差し替え可能です。
- Slack Webhook 等の機密情報はドメイン層では生の値を扱いますが、保存処理では暗号化フックを入れる想定です（現状はプレースホルダ実装）。

拡張案
- 実ネットワーク呼び出しを行う `SlackNotifier` の実実装
- `Timer` の開始時刻を永続化してバックグラウンド復帰時の補正を行う処理

次のアクション
- 変更をコミットしてプッシュするか、続けて別のコンポーネント（例: UI 連携）を実装できます。希望を教えてください。
