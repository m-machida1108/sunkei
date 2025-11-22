**Domain Code Plan**

次のチェックリストは、`mvp_priority` ドメインの簡潔で直感的なドメイン実装を段階的に作成するための計画です。各ステップは完了時にチェックを入れます。各ステップで私の判断が必要な場合は `[Question]` を付けて空の `[Answer]` を用意しています。独自の決定は行わず、あなたの承認を待って次に進みます。

 - [x] **ドキュメント収集**: `docs/construction/mvp_priority` の以下ファイルを読み、ドメイン概念・エンティティ・ユースケースを抽出する。
  - 参照予定ファイル: `domain_model_plan.md`, `user_stories.md`, `interactions_and_sequences.md`, `invariants_and_validations.md`

- [x] **コンポーネントマッピング**: `docs/construction/mvp_priority/components` の各ドキュメントを確認し、`mvp_priority` で再利用または実装が必要なコンポーネント一覧を作成しました。
  - 再利用/実装対象（優先度: 高 → 低）:
    - `Timer` (`timer.dart`) — タイマー本体（最優先、ユーザー要望により最初に実装）
    - `TimerPreset` (`timer_preset.dart`) — 保存可能なプリセット
    - `TimerCollection` / リポジトリ (`timer_collection.dart`) — プリセットの上限管理と永続化（MVP はローカル/インメモリ）
    - `NotificationSetting` (`notification_setting.dart`) — 通知のオン/オフ、参照テンプレートや SlackWebhook の保持
    - `SlackWebhook` (`slack_webhook.dart`) — Webhook の値オブジェクト（保存時は暗号化を想定）
    - `MessageTemplate` (`message_template.dart`) — テンプレートのレンダリング
    - `LocalNotification` (`local_notification.dart`) — ローカル通知のペイロード表現
    - `NotificationService` 抽象 (`notification_service.dart`) — チャネル別実装を差し替え可能にするためのインターフェース
    - 実装クラス: `SlackNotifier` (`notifiers/slack_notifier.dart`), `LocalNotifier` (`notifiers/local_notifier.dart`)
    - オーケストレータ: `NotificationCoordinator` または `notification_coordinator.dart` — `TimerFinished` を受けて `NotificationSetting` を適用し `NotificationService` に要求を渡す

  - 再利用方針:
    - ドメインロジックは `lib/mvp_priority/` 配下に単純に実装（1 クラス = 1 ファイル）します。
    - 永続化は当面インメモリ実装（`TimerCollection` 内で List を使う）とし、将来の置換を容易にするためにインターフェースを用意します。
    - ログや単純なバリデーションは既存の標準ユーティリティを再利用します（特別なライブラリ導入はしない予定）。

  - 実装優先度（次フェーズ）:
    1. `Timer`, `TimerPreset`, `TimerCollection`（動作と永続化・バリデーション）
    2. `NotificationSetting`, `SlackWebhook`, `MessageTemplate`（通知生成ロジック）
    3. `NotificationService` 抽象と `SlackNotifier`/`LocalNotifier`（通知送信の差し替え可能性確保）

  - 備考:
    - ユーザー指定: 最初に `timer` 実装を希望（この計画に従います）。
    - Slack の機密情報は暗号化保存が要件にあるため、永続化層で暗号化フックを設けます（インメモリ実装ではプレースホルダ実装）。

- [x] **コード構造定義**: `docs/inception/step7_tech_architecture.md` の方針に従い、以下の最小構造を提案します（実装前に承認をお願いします）。
  - 目的: ドメイン層を単純に分離し、将来の Data 層／Presentation 層との接続を容易にする。
  - ディレクトリ構成（提案）:
    - `lib/mvp_priority/`
      - `entities/`
        - `timer.dart` — `Timer` エンティティ（状態・振る舞い）
        - `timer_preset.dart` — `TimerPreset`（保存用プリセット）
        - `sequence.dart` — `Sequence`（将来的に使用）
      - `repositories/`
        - `timer_collection.dart` — `TimerCollection` / インターフェース（永続化のラッパー）
      - `notification/`
        - `notification_setting.dart` — `NotificationSetting`（通知ポリシー）
        - `slack_webhook.dart` — `SlackWebhook` 値オブジェクト
        - `message_template.dart` — `MessageTemplate`
        - `local_notification.dart` — `LocalNotification` ペイロード表現
        - `notification_service.dart` — `NotificationService` 抽象インターフェース
        - `notifiers/`
          - `slack_notifier.dart` — `SlackNotifier`（HTTP POST 実装、テスト用モック可）
          - `local_notifier.dart` — `LocalNotifier`（プラットフォーム API 呼び出しの簡易表現）
      - `orchestrator/`
        - `notification_coordinator.dart` — `NotificationCoordinator`（`TimerFinished` を受けて通知要求を組み立てる）
      - `utils/`
        - `time_utils.dart` — 時刻/秒数変換等の小さなユーティリティ
      - `exceptions/`
        - `domain_exceptions.dart` — ドメイン用のカスタム例外定義
    - `test/mvp_priority/` に対応するテストファイルを作成

  - 実装方針:
    - 各クラスは「1 クラス 1 ファイル」の原則で実装します。
    - 永続化は当初インメモリ実装（`TimerCollection` は内部で `List<TimerPreset>` を保持）にして、`TimerCollection` のインターフェースを用意して将来の差し替えを容易にします。
    - 命名/スタイル方針: 既存のリポジトリが Dart で書かれているため `Dart` を前提とします（既に回答あり: `OKです`）。

  [Question] 上記のディレクトリ構成とファイル一覧で実装を開始してよいですか？

  [Answer]
  OK

 - [x] **最小実装の作成**: 各ドメインコンポーネントについて非常にシンプルな実装を行う（各クラスは個別ファイル）。実装方針:
  - インメモリ前提のリポジトリ
  - ログや検証は既存の標準コンポーネントを再利用
  - 設計は単純で可読性優先（例: DTO を避け、ドメインメソッドを直接持たせる）

  [Question] 優先的に実装すべきドメインコンポーネントはどれですか？（例: `timer`, `notification_setting`, `message_template`）

  [Answer]
  timerからお願い
  その後は関連するコンポーネントから実装してください。

- [x] **テストとドキュメント作成**: 各主要クラスについて最小限のユニットテストと、`lib/mvp_priority/README.md` を作成して使い方を説明する。

- [x] **最小実装の作成**: 各ドメインコンポーネントについて非常にシンプルな実装を行う（各クラスは個別ファイル）。実装方針:
  - 実施内容: `Timer`, `TimerPreset`, `TimerCollection`, `NotificationSetting`, `SlackWebhook`, `MessageTemplate`, `LocalNotification`, `NotificationService` 抽象、`SlackNotifier`/`SlackNotifierHttp`/`LocalNotifier`、`NotificationCoordinator`, `Sequence`, `TimeUtils`, `DomainExceptions`, `SecureStore` を実装

- [x] **テストとドキュメント作成**: 各主要クラスについて最小限のユニットテストと、`lib/mvp_priority/README.md` を作成して使い方を説明する。

- [x] **レビュー依頼**: この計画をあなたに提示し、レビューと承認を受ける。

- [x] **実装（ステップ実行）**: あなたの承認後、上のチェックリストを順に実行して、各完了時にこのファイルの該当チェックボックスを更新する。

**注意**: 独自の判断で設計や優先順位を決めません。実装の詳細（ファイル名、クラス名、優先コンポーネントなど）は上の `[Question]` にあなたが記入・承認したら進めます。

---

**次のアクション（提案）**
- あなた: この計画をレビューし、`[Question]` セクションに回答して承認してください。
- 私: 承認を受けたら、ステップ1（ドキュメント収集）を実行し、進捗を更新します。
