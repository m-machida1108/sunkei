# Components — ドメインモデル要約（MVP Priority）

この README は `docs/construction/mvp_priority/components/` にあるドメインコンポーネント文書の一覧と、レビュー時に注目すべきポイントを簡潔にまとめたものです。

目的:
- ドメインコンポーネントの概要を一箇所で確認し、実装に移す前の最終チェックを容易にする。

コンポーネント一覧（短い要約とレビューノート）

- `timer.md` — 単一タイマー（start/tick/pause/stop/finish）。
  - レビューノート: 状態遷移と `remainingSeconds` の境界処理が明確。バックグラウンド再開の挙動は実装ポリシーで決定。

- `timer_preset.md` — 保存可能なプリセット（id/label/duration）。
  - レビューノート: `validate()` と `toTimer()` の責務が明示。保存上限（MAX 5）は `timer_collection` と整合すること。

- `timer_collection.md` — プリセットの集合、永続化（load/save）、上限管理。
  - レビューノート: 永続化前の機密情報暗号化方針が記載済。保存失敗時の UI/ロギング方針を実装で確認。

- `sequence.md` — 複数タイマーを順次実行するプリセット（MVP: 事前定義プリセット）。
  - レビューノート: ステップ遷移のエッジケース（最後のステップ完了時の挙動）を明確にすると良い。

- `notification_setting.md` — ユーザー単位の通知設定（ローカル/Slack 有効化、テンプレ参照）。
  - レビューノート: 通知要求は `NotificationService` に委譲する設計。`enableSlack==true` の場合の検証が実装で必須。

- `slack_webhook.md` — Slack Webhook 値オブジェクト（url/masked 表示）。
  - レビューノート: 保存時の暗号化、UI 表示時のマスク方針を実装と合わせて確認。

- `local_notification.md` — デバイスのローカル通知ペイロード。
  - レビューノート: プラットフォーム固有の最大文字長やトリガ条件を実装で確認。

- `message_template.md` — 変数置換を行うテンプレート（render(context)）。
  - レビューノート: 既定テンプレートと変数一覧（{label},{duration} など）をドキュメントに追記推奨。

共通のレビューポイント（全ファイル共通）
- 永続化方針（保存対象、暗号化、保存場所）が一貫しているか。
- エラー時の UX 方針（Slack 失敗は UI 表示のみ、現段階で自動リトライなし）が実装に反映されること。
- テスト可能性（外部呼び出しを抽象化し、モック注入できる構成）を満たすか。

次のステップ
- この README を受けて最終承認をいただいたので、`docs/construction/mvp_priority/domain_model_plan.md` のステップ9 を完了に更新しました。
- 実装に移る場合、各コンポーネントの詳細設計（API 仕様、永続化スキーマ、インターフェース定義）を作成します。

— 作成者: ドメイン設計支援エージェント
