# NotificationSetting (エンティティ)

目的:
- 通知に関するユーザー単位の設定をまとめる。どのチャネルに通知するか、テンプレート参照、ローカル通知の ON/OFF などを保持する。

主要属性（想定型）:
- `id` : string — 設定の識別子（ユーザーまたはアプリ単位）
- `enableLocal` : bool — ローカル通知の有効/無効
- `enableSlack` : bool — Slack 通知の有効/無効
- `slackWebhook` : SlackWebhook? — Slack のターゲット情報（存在する場合は暗号化保存を想定）
- `messageTemplateId` : string? — 使用するメッセージテンプレートの参照

公開振る舞い:
- `applyFor(timerEvent)` : タイマー終了などのドメインイベントを受け取り、どの通知をトリガーするか判定して通知要求を発行する。
- `updateSlackWebhook(webhook)` : SlackWebhook を更新（検証を含む）。
- `toggleLocal(enable)` : ローカル通知のオン/オフを切り替える。

不変条件 / バリデーション:
- `enableSlack == true` の場合、`slackWebhook` は存在し、形式検証を通すこと。

相互作用メモ:
- 通知送信は `NotificationSetting` が直接行うのではなく、`NotificationService`（設計上の境界）に通知要求を渡す。MVP では `NotificationService` の実装が Slack Webhook とローカル通知のみを扱う。
