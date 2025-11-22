# 相互作用シーケンスと境界条件（ステップ 6 出力）

このドキュメントは MVP の主要ユースケースごとに、ドメインコンポーネント間の相互作用（シーケンス）、発行されるドメインイベント、トランザクション境界、エラー処理の方針を整理したものです。

基本的な前提:
- 永続化はローカルストレージ（アプリ内 DB / SharedPreferences 等）を想定。
- 機密情報（Slack Webhook 等）は保存前に暗号化する。
- 通知送信は外部の HTTP 呼び出し（Slack Webhook）またはデバイスのローカル通知 API で行う。
- Slack 送信失敗時の自動リトライは行わない。UI にエラー表示するのみ。

ドメインイベントの一覧（例）:
- `TimerCreated(timerId, presetId)`
- `TimerStarted(timerId)`
- `TimerTicked(timerId, remainingSeconds)`
- `TimerFinished(timerId)`
- `NotificationRequested(notificationId, channel)`
- `NotificationSent(notificationId, channel)`
- `NotificationFailed(notificationId, channel, reason)`

ユースケース A — タイマー作成・保存フロー

1. ユーザー操作: UI で分（1〜60）を指定して「保存」または「開始」を選択。
2. UI -> ドメイン: `TimerPreset.validate()` を呼び、検証成功後 `TimerPreset` を生成。
3. ドメイン: `TimerCollection.addPreset(preset)` が呼ばれる。
   - トランザクション境界: `addPreset` は永続化層への単一の保存トランザクションで処理する（保存処理が失敗したらエラーを返す）。
4. 永続化層: 保存処理（暗号化が必要なフィールドは保存前に処理）を行う。
5. 成功: UI に保存成功を返す。失敗: UI にエラーを返し、内部ログに詳細を残す。

注意:
- `TimerCollection` は `maxPresets`（MVP: 5）を超えないことを検証する。上限を超える場合はエラーで処理する。

ユースケース B — タイマー実行（開始 → tick → 終了）

1. ユーザー操作: `start()` を呼び出す（`Timer` は `durationMinutes` をもとに `remainingSeconds` を初期化）。
2. ドメイン: `TimerStarted(timerId)` イベントを発行する。
3. 実行ループ: アプリの時計/タイマースレッドが周期的に `tick(elapsedSeconds)` を呼び出す。
   - `tick()` は `remainingSeconds` を減算し、`TimerTicked` を発行することがある（UI 更新用）。
4. `remainingSeconds` が 0 になった時点で `TimerFinished(timerId)` を発行し、`stop()` を実行する。

境界条件と耐障害性:
- `tick()` は外部入力（OS のタイマーやバックグラウンド継続）に依存するため、`elapsedSeconds` の大小や欠落に強い実装とする（負値は無視）。
- アプリが中断/再起動した場合、保存された `TimerPreset` は復元されるが、実行中のタイマーの継続は実装方針次第（MVP では実行中の永続化は必須でない）。

ユースケース C — タイマー終了時の通知フロー

1. `TimerFinished(timerId)` を受け取ったドメイン側のオーケストレーター（例: `NotificationCoordinator`）が `NotificationSetting.applyFor(timerEvent)` を呼ぶ。
2. `NotificationSetting` は設定に応じて、以下の通知要求を作成する:
   - ローカル通知要求 (`LocalNotification`) — `enableLocal == true` の場合
   - Slack 通知要求 — `enableSlack == true` かつ `slackWebhook` が存在する場合
3. それぞれの要求を `NotificationService` に渡す。`NotificationService` はチャネル別の実装（`SlackNotifier`, `LocalNotifier`）を持つ。
4. `SlackNotifier` は HTTP POST を実行して結果を待つ。
   - 成功 (2xx): `NotificationSent` イベントを発行する。
   - 失敗: `NotificationFailed` イベントを発行し、UI に「送信失敗」ステータスを表示する（自動リトライは行わない）。
5. `LocalNotifier` はデバイス API を呼び出し、成功/失敗に応じて同様にイベントを発行する。

境界条件:
- 通知処理は外部システム呼び出しを伴う非同期処理。通知送信は UI スレッドをブロックしない。
- 機密情報扱い: `SlackWebhook.url` は保存/ログ出力時にマスクまたは暗号化する。

ユースケース D — 永続化エラー / 通知失敗時の扱い

- 永続化エラー:
  - 保存操作が失敗した場合、ドメインはエラーを返し、UI はユーザーに保存失敗を表示する。
  - 可能であればロールバックを行い、アプリの整合性を保つ。
- 通知失敗:
  - Slack の HTTP エラーやタイムアウトは `NotificationFailed` を発行し、UI に失敗を表示するのみ。
  - 自動リトライは行わないため、必要であれば将来的にリトライ機構やキューイングの設計を提案する。

追加の観点
- 非同期処理の追跡: `NotificationRequested` に一意の `notificationId` を付与し、送信結果を紐づけてログ/UI に反映する。
- テストのしやすさ: `NotificationService` を抽象化して、ユニットテストではモックを注入できるようにする（設計上の推奨）。

まとめ:
- このドキュメントはユースケース単位の相互作用を洗い出し、トランザクション境界とエラー方針を明示しました。次は個々のコンポーネントドキュメントを最終化し、全体レビューに進みます。
