# 繰り返し (Repeat) 機能設計案

## 目的
一定時間のタイマーを自動的に複数回連続実行したい、もしくは異なる間隔で組み合わせたいニーズに応える。集中/休憩サイクルやトレーニングインターバルなど。

## 選択肢
### 方式A: Preset拡張
`TimerPreset` に以下フィールドを追加:
- `repeatCount` (int? > 1 で繰り返し回数。null/1 は繰り返し無し)
- `repeatIntervalMinutes` (int? 各回の開始間隔。null は直列即時開始)

実行フロー:
1. 最初の endTime を既存ロジックで開始。
2. 完了 → Slack/ローカル通知送信。
3. `completedRepeats < repeatCount` の場合、`repeatIntervalMinutes` 分後の endTime を再計算し再スケジュール。
4. 最終回終了で通常完了処理（pending Slack flush 等）。

永続化変更:
- SharedPreferences に `sunkei_running_repeat_state` JSON: `{presetId, totalCount, doneCount, nextEnd, intervalMinutes}`

利点:
- 単一プリセットベースで簡易な繰り返しが可能。
欠点:
- 異なる長さのステップを表現できない。
- UI 設定項目増加による複雑化。

### 方式B: Sequence (既存シーケンス機能活用)
既存シーケンス管理（もし導入/計画済み）を利用し、各ステップに `durationMinutes` と任意テンプレートを割り当て。繰り返しは:
- UI で「シーケンス X を N 回繰り返す」オプション。
- 内部状態 `{sequenceId, repeatCount, currentRepeat, currentStepIndex}` を永続化。

利点:
- ステップごとに異なる長さ・テンプレートが設定可能。
- 拡張（条件分岐、休憩挿入等）への拡張性が高い。
欠点:
- 初期学習コストが高い。
- 実装が方式Aより大きい。

## 比較
| 観点 | 方式A | 方式B |
|------|-------|-------|
| 実装工数 | 低 | 中〜高 |
| 柔軟性 | 低 | 高 |
| UI複雑度 | 低〜中 | 中 |
| 拡張余地 | 制限多 | 大きい |

## 推奨
長期的拡張を考慮し方式B (Sequence) を推奨。初期は方式Aの MVP を先行し、ユーザー要望が複雑化した時点で Sequence UI を段階導入するハイブリッド戦略も可能。

## MVP 実装優先案 (段階)
1. Phase1: 方式A の `repeatCount` + 直列開始 (interval 無し)。
2. Phase2: `repeatIntervalMinutes` を追加（休憩挿入）。
3. Phase3: Sequence 機能公開（異なる durations / templates）。
4. Phase4: Sequence の繰り返し回数 / 条件停止 / 休憩自動挿入。

## UI ワイヤ概要 (方式A)
- プリセット作成画面: 追加フィールド
  - 繰り返し回数 (整数, デフォルト1)
  - 間隔(分) (繰り返し回数>1の時のみ表示)
- 実行画面: `回数: 2/5` 表示、残り合計時間ゲージ or 現在ステップ残り時間と総進捗バー。

## 永続化例 (方式A)
```json
{
  "presetId": "uuid-123",
  "totalCount": 5,
  "doneCount": 2,
  "nextEnd": 1732443600000,
  "intervalMinutes": 1
}
```

## 通知/Slack 連携
- 各回終了時: 通常終了と同一メッセージ + `(2/5)` などの進捗附記。
- 最終回終了時: 進捗附記 + 完了文言強調（例: "全回終了"）。

## リトライ影響
- Slack pending は各回終了毎に生成されうる。キーに回インデックスを含めるか、連結メッセージ方式にするか要検討。
  - シンプル案: 各回独立イベントID (`repeatIndex`) を含め JSON に保存し逐次 flush。

## 次ステップ
- 方式A 実装可否の決定。
- フィールド追加による既存 `TimerPreset` 互換性確認 (null 安全)。
- UI ラベル日本語: "繰り返し回数", "間隔(分)", "回目" など。

---
更新: 2025-11-24
