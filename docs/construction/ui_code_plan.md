# UI Implementation Plan

このドキュメントは `mvp_priority` ドメイン用に作成する UI 側の実装計画です。目的はドメイン実装（既に完了）をユーザーが操作できる形に結びつけ、シンプルでテスト可能な UI を作ることです。

各ステップを順に実行し、完了したらチェックを入れます。実装の判断が必要な点は `[Question]` として提示し、下に `[Answer]` を用意してください。

**前提**
- ドメイン層は `lib/mvp_priority/` に実装済みであり、UI からはその API を呼ぶ想定です。
- 基本実装は Flutter（Dart）で行う想定です（未確定事項は下の `[Question]` を参照）。

- [x] **ステップ 1 — 環境とスキャフォールド**
  - 概要: Flutter プロジェクト（または既存リポジトリ内の UI パッケージ）を用意し、以下のディレクトリを作る: `lib/ui/` → `screens/`, `widgets/`, `state/`, `services/`, `styles/`。
  - 成果物: 最小の `main.dart` と初期画面（空のホーム画面）。

- [x] **ステップ 2 — ルーティングとナビゲーション構成**
  - 概要: 各画面（タイマー作成、タイマー実行、プリセット一覧、通知設定、テンプレート編集、シーケンス）へ遷移するためのルーティングを設計。
  - 成果物: ルート一覧、`Navigator` 設定、ダミー画面への遷移確認。

- [x] **ステップ 3 — タイマー作成画面（Create Timer）**
  - 概要: 分数入力（1〜60）と保存/開始ボタン。検証はドメインの `TimerPreset.validate()` を利用。
  - 成果物: UI 入力フォーム、検証エラー表示、`TimerCollection.addPreset()` 呼出しの実装。

- [x] **ステップ 4 — タイマー実行画面（Run Timer）**
  - 概要: 残り時間表示（mm:ss）、進捗バー、`start/pause/resume/stop` ボタン、`tick()` 呼出しのタイマー駆動（`Timer.periodic` など）。終了時に `TimerFinished` を発行して `NotificationCoordinator` を呼ぶ。
  - 成果物: 実行・一時停止・再開の動作、終了時の通知トリガー確認。

- [x] **ステップ 5 — プリセット一覧（Presets）**
  - 概要: 保存済プリセットの一覧表示、削除、編集（簡易）。`maxPresets` の制約を UI 上でも表示。
  - 成果物: プリセット一覧画面、削除ダイアログ、編集画面への遷移。

- [x] **ステップ 6 — 通知設定画面（Notification Settings）**
  - 概要: `NotificationSetting` を編集する UI。Slack Webhook 入力（マスク表示/除去）、ローカル通知のトグル、テンプレート選択。Webhook は `SecureStore` 経由で保存する。
  - 成果物: 設定保存の UI、保存確認、`NotificationRepository` 経由の永続化テスト。

- [x] **ステップ 7 — メッセージテンプレート編集（Message Template）**
  - 概要: テンプレート編集（プレースホルダ `{label}` `{duration}` 等のプレビュー機能）。簡易的な変数検証。
  - 成果物: テンプレート一覧/編集画面、レンダリングプレビュー。

- [x] **ステップ 8 — シーケンス起動画面（Sequence）**
  - 概要: 予め定義されたシーケンス（例: 作業60/休憩20）を一覧から選択して開始する UI。シーケンス中の現在ステップ表示。
  - 成果物: シーケンス選択と実行遷移、ステップ遷移の UI 表示。

- [x] **ステップ 9 — 状態管理とドメイン接続**
  - 概要: UI とドメインの接続用に状態管理を導入（Provider / Riverpod / GetIt 等）。依存注入パターンを確立し、テストしやすい構成にする。
  - [Question] 状態管理ライブラリの希望はありますか？（例: `Provider` / `Riverpod` / `GetIt`）
  - [Answer]
  Riverpodが良いな
  - 成果物: `TimerCollection`, `NotificationCoordinator`, notifier の Riverpod プロバイダを追加し、`DomainAdapter` をプロバイダ経由で注入する構成に変更しました。

 - [x] **ステップ 10 — ウィジェットテスト / 統合テスト**
  - 概要: 各画面のウィジェットテスト、重要なユーザーフロー（作成→開始→終了→通知）をカバレッジする統合テストの骨格。
  - 成果物: `test/widget/` にウィジェットテスト、`integration_test/` に E2E スケルトン。

実施内容:
- `app/test/run_timer_screen_test.dart` を追加（`RunTimerScreen` の開始→tick→終了を検証）。
- `app/test/sequence_runner_screen_test.dart` を追加（短いシーケンスを実行して完了を検証）。

- [ ] **ステップ 11 — アクセシビリティ / レスポンシブ対応**
  - 概要: 主要画面を小〜大サイズで確認し、アクセシビリティラベルや大文字表示の確認。

 - [x] **ステップ 12 — ドキュメントと実行手順**
  - 概要: `docs/construction/ui_README.md` を作成し、Flutter のセットアップ（SDK バージョン、依存）、ビルド・テスト手順を記載。
  - 成果物: `docs/construction/ui_README.md` を追加しました（macOS/zsh 向けの Flutter セットアップ、実行、テスト、トラブルシュート手順を含む）。

---

【実装方針（簡潔）】
- 最小限の UI をまず作り、ドメインロジックは既存の実装を呼ぶだけに留める（ロジックを UI に置かない）。
- テスト優先: 画面ごとのウィジェットテストを作成し、重要フローは統合テストで検証する。
- プラットフォーム差分は最小に（Material でスタートし、必要なら Cupertino を追加）。

【質問（要回答）】
- [Question] UI フレームワークは `Flutter` でよいですか？（推奨: はい）
  [Answer]
  FlutterでOKです

- [Question] 状態管理はどれを希望しますか？ (`Provider` / `Riverpod` / `GetIt` 等)
  [Answer]
  Riverpodでお願いします

- [Question] 実機でのバックグラウンド継続（Foreground Service 等）を今フェーズで実装しますか？（`Yes`/`No`）
  [Answer]
  Yes

---

次のアクション
1. この計画をレビューして [Question] に回答・承認してください。
2. 承認を受けたら、ステップ1（スキャフォールド）を実装し、進捗を TODO に反映します。
