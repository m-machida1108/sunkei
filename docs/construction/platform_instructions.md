# プラットフォーム別：通知・バックグラウンド検証手順

このドキュメントは `app/` のローカル通知、バックグラウンド動作、Slack 送信の動作確認を実機で行うための手順とヒントをまとめたものです。

## 共通前提
- Flutter SDK がインストール済み。
- 実機がデバッグ接続できる（Android：USB デバッグ、iOS：開発用プロファイル）。
- `flutter pub get` を実行して依存関係を解決していること。

## Android 実機検証
1. 必要コマンド
```bash
cd app
flutter clean
flutter pub get
flutter run --release -d <device-id>
```
2. 確認ポイント
- 通知が届くか（アプリをフォアグラウンド・バックグラウンドで確認）
- `sunkei_notification_id` によって通知のキャンセルが行えるか
- Slack webhook の送信が行えるか（ネットワークがある場合）

3. トラブルシュート
- 通知が来ないときは端末設定でアプリの通知を許可しているか確認
- Android 12 以降は通知権限に差分があるため、端末の OS バージョン差を確認

## iOS 実機検証
1. 必要コマンド
```bash
cd app
flutter clean
flutter pub get
flutter run --release -d <ios-device-id>
```
2. 確認ポイント
- 通知許可ダイアログを許可した状態で通知が届くか
- アプリ復帰時に `sunkei_running_end` を読み直して残り時間が正しいか
- Slack 送信の再試行が復帰時に行われるか

3. 注意点
- iOS のバックグラウンド制約により、完全にバックグラウンド中に HTTP 送信が保証されません。重要な通知はサーバー側での送信を検討してください。

## テストの実行（ローカル）
- 既存のユニットテストを個別に実行して問題箇所を切り分けてください。
```bash
cd app
flutter test test/slack_retry_service_test.dart -r expanded
flutter test test/run_timer_persistence_test.dart -r expanded
```

## 推奨事項
- 実機での検証を優先すること（エミュレータは挙動が異なることが多いため）。
- 端末の時刻・タイムゾーン変更を想定したテストケースを別途用意すること。
