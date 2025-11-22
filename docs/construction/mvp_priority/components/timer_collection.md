# TimerCollection / TimerRepository（概念)

目的:
- 保存された複数の `TimerPreset` を管理するドメイン概念。永続化・取得・上限管理を行う。

主要責務 / 属性（想定）:
- `presets` : List<TimerPreset> — 現在保存されているプリセット一覧
- `maxPresets` : int — 保存上限（MVP: 5）

公開振る舞い:
- `addPreset(preset)` : 上限を超えないことを確認して追加。上限超過時はエラーを返す。
- `removePreset(presetId)` : 指定プリセットを削除する。
- `listPresets()` : すべてのプリセットを返す。
- `load()` : 永続化層から読み出して `presets` を初期化する。
- `save()` : 現在の `presets` を永続化層に保存する（暗号化が必要なフィールドは保存前に処理する）。

不変条件 / バリデーション:
- `presets.length` は `0` 以上 `maxPresets` 以下。
- 各 `TimerPreset.durationMinutes` は有効範囲内。

相互作用メモ:
- 永続化はローカルストレージ（ファイル/DB/SharedPreferences 等）を想定。`SlackWebhook` など機密性の高いデータは暗号化して保存する方針。
