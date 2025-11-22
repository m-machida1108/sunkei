## Step7: 技術選定とアーキテクチャ設計

作成日: 2025-11-15

目的: クロスプラットフォーム（Android優先）での実装方針、主要ライブラリ、モジュール構成、通知・バックグラウンド実行戦略を決定し、実装ガイドラインを用意する。

前提
- 対応プラットフォーム: Android と iOS（クロスプラットフォームで開発、Android優先）
- Slack 連携: 初期は Incoming Webhook（step5 参照）
- データ保存: 機密は Keychain / Keystore、その他は SQLite 系を想定

---

1) 技術選定（推奨）

- クロスプラットフォームフレームワーク: Flutter（推奨）または React Native（代替）
  - 理由（Flutter 推奨）:
    - 単一コードベースでネイティブ同等の UI 性能が得られる。Android デザインの再現性が高い。
    - 豊富なプラグイン（バックグラウンド処理、ローカル通知、セキュアストレージ、SQLite サポート）
    - Hot reload により開発効率が高い
  - React Native を選ぶ場合の利点: JS エコシステム活用、既存 JS 人材の親和性

- 言語: Dart (Flutter) / TypeScript (React Native)

- 推奨ライブラリ（Flutter 環境を想定）:
  - ローカル DB: SQLDelight / sembast / sqflite（SQLDelight は型安全で推奨）
  - セキュアストレージ: flutter_secure_storage（Keychain/Keystore を利用）
  - ローカル通知: flutter_local_notifications
  - バックグラウンド処理: WorkManager（Android 側）、iOS では Background Fetch / Local Notifications と組み合わせ
  - DI / アーキテクチャ: Provider / Riverpod / GetIt（好みで選択）
  - HTTP クライアント: Dio / http

---

2) 高レベルアーキテクチャ

アプリは以下のレイヤーで構成する（清潔アーキテクチャを意識）。

- Presentation 層: Flutter Widgets（UI）、ViewModels / State 管理（Provider / Riverpod）
- Domain 層: ビジネスロジック（Timer の進行、シーケンス管理、通知トリガー）
- Data 層: リポジトリ実装、ローカル DB（SQLDelight）、セキュアストア（Webhook）、HTTP クライアント

依存関係は上位から下位へ向ける（Presentation -> Domain -> Data）。

モジュール分割（候補）:
- core: 共通ユーティリティ、定義（型、定数）
- storage: DB と SecureStore の実装
- timer: タイマー/シーケンスのロジック、ステートマネジメント
- notification: Slack 送信ロジック、ローカル通知インターフェース
- ui: 画面ウィジェットとスタイル

---

3) タイマー実行とバックグラウンド戦略

問題:
- モバイル OS はバックグラウンドでアプリを停止する場合があり、継続的なカウントダウンには制約がある。

方針:
- フォアグラウンド時: アプリ内のタイマー（高精度）で表示と挙動を担当
- バックグラウンド時 / 端末ロック:
  - Android: Foreground Service（長時間の連続処理を行う場合）または WorkManager を検討。ローカル通知でユーザーに終了を通知。
  - iOS: 実行制限が厳しいため、ローカル通知と補正ロジック（アプリ復帰時に経過時間を補正）をメインにする。
- 実装案:
  - 実行開始時に開始時刻を保存（UTC タイムスタンプ）。タイマーは経過時間 = now - startTime を用いて算出する。これにより OS によるサスペンドからの復帰で補正が可能。
  - 長時間の正確な連続稼働を要求する場合、Android では Foreground Service を使い通知を出す。

注意: Foreground Service はバッテリー影響や UX に配慮（明示的にユーザーが許可）する必要がある。

---

4) 通知設計（ローカル & Slack）

- ローカル通知: タイマー終了時に確実にユーザーへ通知するために使用。
- Slack 通知: step5 の仕様に従い Incoming Webhook を POST。
- 失敗時は再試行を内部キューに入れ、UI でステータスを反映。

---

5) ストレージ実装パターン

- 機密（Webhook）: 抽象 SecureStore を定義し、プラットフォーム別実装で Keychain / Keystore を使用
- 構造化データ: SQLDelight（型安全 SQL）を推奨。代替として Room（native Android）や sqflite（軽量）を検討

サンプル構成（Flutter）:
- packages/
  - core/
  - data/
    - storage/
      - sql/ (SQLDelight schema)
      - secure_store.dart (flutter_secure_storage wrapper)
    - api/
  - domain/
    - timer_usecases.dart
  - presentation/
    - ui/

---

6) CI / テスト戦略

- CI: GitHub Actions（推奨）
  - Linting, format check
  - Unit tests (Dart / JS)
  - Integration tests: エミュレータを用いた簡易 E2E

- テスト:
  - 単体テスト: Domain 層のタイマー/シーケンスロジック
  - モックテスト: Slack API 呼び出しのモック、再試行ロジック
  - E2E: 実機またはエミュレータで UI フローを検証（開始→終了→Slack送信）

---

7) セキュリティとプライバシー留意点

- Webhook は暗号化保存、ログに平文を出力しない
- 外部通信は TLS を必須とし、証明書検証はデフォルトで有効
- プライバシーポリシーに送信動作と保存方針を明記

---

8) 移行・拡張のための設計留意点

- 将来的に Bot/OAuth に移行しやすいよう、Notification 層を抽象化して Provider を切り替えられるようにする
- シーケンスや TimerSetting のスキーマには version フィールドを持たせ、マイグレーションを容易にする

---

受け入れ基準（Step7 完了の定義）
- クロスプラットフォームの実装方針が決まり、主要ライブラリ候補がリスト化されていること
- バックグラウンド / 通知の戦略が文書化され、実装上のリスクと対応案が示されていること
- 開発チームが参照できるモジュール構成と初期 CI テスト方針が示されていること

---

次のアクション
1. この設計をレビューして修正点を指示してください。
2. 承認後、実装候補（ライブラリの比較表）とサンプル雛形コード（保存 API、Slack 呼び出しの簡易実装）を作成します。

*** End Patch