# MessageTemplate (エンティティ / 値オブジェクト)

目的:
- 通知メッセージのテンプレートを表す。変数置換（例: {label}, {duration}）を行い、送信メッセージを生成する。

主要属性（想定型）:
- `id` : string
- `template` : string — 変数を含むテンプレート文字列
- `description` : string? — 管理用の説明

公開振る舞い:
- `render(context)` : コンテキスト（map キー->値）を受け取り、テンプレート内の変数を置換して最終メッセージ文字列を返す。
- `validate()` : テンプレート内の変数参照が想定されるキーと整合するかを軽く検証する。

不変条件 / バリデーション:
- `template` は空であってはならない（ただしデフォルトテンプレートは別途用意する）。

相互作用メモ:
- `NotificationSetting` は `messageTemplateId` を参照し、送信時に `MessageTemplate.render()` を呼んで実際のメッセージを得る。
