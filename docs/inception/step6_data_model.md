## Step6: データモデルとローカル保存戦略設計

作成日: 2025-11-15

目的: タイマー設定、繰り返し（シーケンス）、連携先（Webhook）などのデータモデルを定義し、クロスプラットフォームで安全に保存する戦略を確立する。

概要（設計方針）
- クロスプラットフォーム実装を前提に、データの永続化はプラットフォーム固有の安全領域（Android: EncryptedSharedPreferences/Keystore、iOS: Keychain / Secure Enclave）を利用する。非機密データは軽量 DB（SQLite / Room / sqflite）を利用する。
- 機密情報（Webhook URL 等）は必ず暗号化して保存し、表示時はマスクする。
- データモデルは後方互換（マイグレーション）を想定してバージョン管理する。

---

1. データモデル（主要エンティティ）

A. TimerSetting
- 説明: 単発で使うタイマーの設定（タイトル・時間・プリセット名など）
- フィールド例:
  - id: string (UUID)
  - title: string (例: "集中作業")
  - minutes: integer (1..60)
  - presetName: string | null
  - createdAt: ISO8601 timestamp
  - updatedAt: ISO8601 timestamp

B. Sequence (繰り返し/シーケンス)
- 説明: ステップの順序を持つ複合タイマー（例: 60min 作業 -> 20min 休憩）
- フィールド例:
  - id: string (UUID)
  - name: string (例: "Morning Focus")
  - steps: array of Step (順序を保持)
  - loopMode: enum {INFINITE, COUNT}
  - loopCount: integer (loopMode == COUNT のときの回数)
  - createdAt / updatedAt

C. Step
- 説明: Sequence を構成する各要素
- フィールド例:
  - id: string (UUID)
  - label: string (例: "作業", "休憩")
  - minutes: integer (1..60)
  - notifyOnEnd: boolean (ステップ終了時に Slack 通知を送るか)

D. WebhookConfig
- 説明: Slack の Incoming Webhook 設定
- フィールド例:
  - id: string (UUID)
  - displayName: string (任意)
  - webhookUrlEncrypted: string (暗号化文字列)
  - lastTestStatus: enum {UNKNOWN, SUCCESS, FAILED}
  - createdAt / updatedAt

E. AppSettings
- 説明: アプリ全体の設定（ユーザープロファイル名、通知設定等）
- フィールド例:
  - userName: string
  - defaultPresetId: string | null
  - analyticsOptIn: boolean

---

2. 保存戦略と配置

- 機密情報 (WebhookConfig.webhookUrlEncrypted):
  - Android: EncryptedSharedPreferences または Keystore を利用して暗号化保存
  - iOS: Keychain（可能なら Secure Enclave）を利用
  - クロスプラットフォーム層: 保存/取得の抽象インターフェースを用意（例: SecureStore.save(key, value)）

- 非機密・構造化データ (TimerSetting, Sequence, Step, AppSettings):
  - 優先: SQLite（Android: Room / iOS: CoreData / クロス: sqflite や SQLite ラッパー）
  - 理由: クエリ、整合性、拡張（検索・フィルタ）に有利
  - 代替: 小規模なら JSON ファイル化してアプリディレクトリへ保存（ただし検索性が劣る）

- キャッシュ/一時操作データ:
  - 一時的な実行状態（現在残り時間、現在ステップ等）はメモリ管理。アプリ終了時にスナップショットを保存して復元可能にする（例: lastRunState）。

---

3. API（抽象層）提案

クロスプラットフォーム実装向けに、以下のインターフェースを定義します（擬似的な TypeScript/Interface 表記）。

interface SecureStore {
  saveSecret(key: string, value: string): Promise<void>
  getSecret(key: string): Promise<string | null>
  deleteSecret(key: string): Promise<void>
}

interface DB {
  saveTimerSetting(timer: TimerSetting): Promise<void>
  getTimerSettings(): Promise<TimerSetting[]>
  saveSequence(seq: Sequence): Promise<void>
  getSequences(): Promise<Sequence[]>
  // ...その他 CRUD
}

上記インターフェースをプラットフォームごとに実装し、ビジネスロジックは抽象層を呼び出す。

---

4. マイグレーションとバージョニング

- DB スキーマはバージョン番号を持ち、アップデート時にマイグレーションスクリプトを順次適用する。
- 重要: 機密情報の暗号化方式を変更する場合は、既存データを安全に移行する手順（旧キーで復号 → 新方式で再暗号化）を設計する。

---

5. 同期・バックアップの考慮（将来拡張）

- ローカル保存が基本だが、ユーザーが複数デバイスで復元したい要望が出た場合に備え、エクスポート/インポート機能（エクスポート時は機密情報を除去またはユーザー提供の暗号鍵で保護）を用意する。
- いつバックアップするか: ユーザー明示操作またはオプションで自動バックアップ（端末のクラウドストレージ経由）を検討。機密情報はバックアップ対象外が望ましい。

---

6. テストケース（データ層）

- 保存・取得: TimerSetting / Sequence / WebhookConfig を保存後に取得しフィールドが一致することを確認
- 暗号化: WebhookConfig を保存して、保存ストレージ上の生データが平文で見えないことを確認
- マイグレーション: 古いスキーマデータを読み込み、新スキーマへ移行できることを検証
- 同時アクセス: 複数スレッド/コルーチンからの読み書きで競合やデータ破壊が起きないことを確認

---

7. セキュリティ考慮事項

- Webhook URL は可能な限り短期間でのみ表示し、通常はマスク状態とする。
- ローカルログに Webhook の実体やプレーンな機密情報を出力しない。
- サードパーティライブラリを利用する場合、依存ライブラリのセキュリティアナウンスに注意し、定期的に依存関係を更新する。

---

8. 受け入れ基準（Acceptance Criteria）

- TimerSetting / Sequence が保存・編集・削除でき、アプリ再起動後も復元されること
- WebhookConfig の保存は暗号化されていること（サンプル検証で平文が露出しない）
- マイグレーション戦略が存在し、簡単なスキーマ変更を適用して既存データが失われないこと

---

次のアクション
1. このデータモデル案をレビューし、修正点があれば具体的に指示してください（例: フィールド追加、外部IDの扱い等）。
2. 承認後、実装パターン（ライブラリ候補: Room, sqflite, SQLDelight など）とサンプル保存関数の雛形を作成します。

*** End Patch