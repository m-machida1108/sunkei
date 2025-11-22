# TimerPreset (値オブジェクト / エンティティ)

目的:
- ユーザーが保存・再利用するタイマー設定を表す。UI 上で選択・編集され、`Timer` の生成に使用される。

主要属性（想定型）:
- `id` : string — 一意識別子（保存時に付与）
- `label` : string — 表示用ラベル
- `durationMinutes` : int — 分単位の時間（1〜60）
- `createdAt` : datetime

公開振る舞い:
- `validate()` : 属性が不変条件を満たすか検証し、失敗ならエラーを返す。
- `toTimer()` : このプリセットから `Timer` を生成する（新規実行用）。

不変条件 / バリデーション:
- `durationMinutes` は 1 以上 60 以下。
- `label` は空であっても許容。ただし長さ制限（例: 100 文字）が望ましい。

相互作用メモ:
- `TimerCollection` に保存され、アプリ再起動後に読み出される。保存上限（MAX 5 セット）は `TimerCollection` の責務で管理する。
