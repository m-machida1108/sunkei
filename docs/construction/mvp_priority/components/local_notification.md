# LocalNotification (値オブジェクト / 概念)

目的:
- デバイス上のローカル通知に必要な情報を表す。Slack が利用できない場合や即時通知を行いたい場合に使用する。

主要属性（想定型）:
- `title` : string
- `body` : string
- `triggerAt` : datetime? — 即時実行なら null

公開振る舞い:
- `toSystemPayload()` : デバイスの通知 API に渡すためのペイロードを生成する。

不変条件 / バリデーション:
- `title` / `body` は空でないこと（短すぎる/長すぎる場合は UI 側で整形）。

相互作用メモ:
- `NotificationSetting.applyFor()` がローカル通知の要求を生成し、`NotificationService` のローカル通知実装に渡す想定。
