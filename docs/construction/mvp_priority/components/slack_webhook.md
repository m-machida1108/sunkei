# SlackWebhook (値オブジェクト)

目的:
- Slack Incoming Webhook の情報をドメイン上で扱うための値オブジェクト。保存時は機密情報として扱う。

主要属性（想定型）:
- `url` : string — Webhook の完全 URL
- `displayName` : string? — 保存時の識別用ラベル（例: "team-general"）

公開振る舞い:
- `validate()` : URL のフォーマットが Slack Webhook として妥当かを検証する（基本的なスキーマチェック）。
- `masked()` : UI 表示用に一部マスクした文字列を返す（平文表示は避ける）。

不変条件 / バリデーション:
- `url` は HTTP/HTTPS 形式で、Slack の Incoming Webhook の典型的パターンに合致すること（完全一致は実装依存）。

相互作用メモ:
- 永続化時は暗号化を前提とする。ドメイン層では生の URL を扱うが、保存/読み出しの責務は `TimerCollection`/リポジトリ層で処理する。
