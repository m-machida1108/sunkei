# Timer (エンティティ)

目的:
- ユーザーが作成・実行する単一のタイマーを表す。実行状態と残り時間を管理するドメインの中心概念。

主要属性（想定型）:
- `id` : string — 一意識別子
- `label` : string? — ユーザー向けラベル（省略可）
- `durationMinutes` : int — 設定時間（分、1〜60）
- `remainingSeconds` : int — 実行中の残り秒数
- `state` : enum {Stopped, Running, Paused} — 現在の状態
- `createdAt` : datetime

公開振る舞い（ビジネスメソッド）:
- `start()` : タイマーを開始し `state` を `Running` にする。`remainingSeconds` を `durationMinutes * 60` に初期化（Stopped からの遷移）。
- `tick(elapsedSeconds)` : 経過秒数を受け取り `remainingSeconds` を減らす（負にならない）。残り 0 になったら `stop()` を発火して終了イベントを生成する。
- `pause()` : 実行中のみ有効。`state` を `Paused` にする。
- `resume()` : 一時停止中のみ有効。`state` を `Running` にする。
- `stop()` : 停止状態にし `remainingSeconds` を 0 または初期値にリセットする（ユースケースに応じて設計）。
- `toPreset()` : 現在の設定（duration, label）を `TimerPreset` に変換する（保存用）。

不変条件 / バリデーション:
- `durationMinutes` は 1 以上 60 以下であること。
- `remainingSeconds` は 0 以上であること。
- 状態遷移は論理的に制約される（例: `pause()` は `Running` のときのみ許可）。

相互作用メモ:
- タイマー終了時はドメインイベント `TimerFinished(timerId)` を発行し、通知送信や UI 更新がトリガーされる。
