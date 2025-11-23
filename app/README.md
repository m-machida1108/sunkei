# Sunkei (app)

このフォルダは Sunkei アプリの Flutter UI 部分です。ここではローカル通知や Slack webhook の設定、実機での確認手順を簡潔にまとめます。

前提
- Flutter SDK がインストールされ、`flutter` コマンドが利用可能であること。
- Android エミュレータまたは iOS シミュレータ / 実機がセットアップされていること。

依存関係取得
```bash
cd app
flutter pub get
```

テスト
```bash
flutter test -r expanded
```

通知（ローカル通知）
- Android / iOS ともにユーザー許可が必要です。アプリ起動後に通知の許可を求めるダイアログはプラグイン側で出せます。
- Android: `AndroidManifest.xml` に通知チャネル設定や権限を追加してください（通常は自動で動作しますが、カスタム要件がある場合は確認してください）。

Slack webhook 設定
- 設定画面（設定 → Slack webhook）で webhook URL を保存できます。
- 端末から直接送信しますが、iOS のバックグラウンド制約により送信が保証されないため、重要通知はサーバー経由の送信を推奨します。

バックグラウンド動作について
- タイマーは終了時刻（endTime）ベースで管理します。アプリが復帰した際に残り時間を再計算します。
- 終了時はローカル通知をスケジュールします（`flutter_local_notifications` を使用）。通知は `sunkei_notification_id` で追跡・キャンセルします。
- Slack 通知は失敗した場合にローカルにキュー保存し、アプリ復帰時に再試行します（最大試行回数とバックオフを適用）。

デバッグと注意点
- エミュレータでは通知の挙動が実機と異なる場合があります。実機での確認を推奨します。
- 通知が表示されない場合、端末の通知設定やアプリの権限を確認してください。

問題があれば `test` を実行して失敗箇所を確認し、該当コードを調整してください。
# sunkei App (UI scaffold)

Minimal Flutter scaffold for the `sunkei` project UI.

Quick start

1. Install Flutter SDK: https://flutter.dev/docs/get-started/install
2. From repository root run:

```bash
cd app
flutter pub get
flutter run
```

This is a minimal scaffold. The UI will be wired to the domain in `lib/mvp_priority/` later.
