# Sunkei App

Sunkei は、タイマー完了をローカル通知と Slack に知らせる Flutter アプリです。タブ（作る / 計る / 設定）でプリセット作成・実行・通知/Slack設定・メッセージテンプレート管理が可能です。

## 要件
- Flutter 3.22+ / Dart 3.4+
- iOS / Android 実機またはエミュレータ

## セットアップ & 実行
```sh
cd app
flutter pub get
flutter run
```

## テスト
```sh
cd app
flutter test -r expanded
```

## 機能
- 作る: 分数・任意ラベル・任意テンプレートを持つタイマープリセット作成。
- 計る: プリセット一覧→開始。endTime ベースでバックグラウンド継続。終了時に通知。
- 設定: Slack Webhook / ローカル通知 ON/OFF、テンプレート CRUD。
- Slack 送信失敗時は永続キュー＋指数バックオフ再試行。

## 通知とパーミッション
- Android 13+: 通知権限を起動時リクエスト。
- Android 12+/14+: 正確なアラーム (`SCHEDULE_EXACT_ALARM`) を使用。不可の場合は近似スケジュールにフォールバック。
- iOS: 通知許可ダイアログで許可が必要。

## Slack 通知
- 設定画面で Webhook URL を保存（形式バリデーションあり）。
- 送信 2xx 以外 / 例外時は `sunkei_pending_slack` に保存し後で再試行。
- テンプレートを選択してメッセージ本文に反映。

## メッセージテンプレート
- 複数行定義可。プリセット作成時に選択→完了通知（ローカル/Slack）へ適用。

## 既知の注意点
- Android 14 で正確アラーム権限がオフ：通知遅延の可能性。
- ネットワーク断続時：Slack再試行はアプリ起動中のみ。長期欠落時は手動送信検討。

## 繰り返し(Repeat) 仕様案
詳述: `docs/construction/mvp_priority/components/repeat_setting.md`
1. Preset拡張方式: `repeatCount` / `repeatIntervalMinutes` を追加し連続実行。
2. Sequence推奨方式: 既存シーケンス管理機能を活用し柔軟なステップ構成。
推奨: Sequence方式（柔軟性・拡張性）。簡易UIニーズが高まれば方式1を追加実装。

## ライセンス
リポジトリルートの `README.md` 参照。
