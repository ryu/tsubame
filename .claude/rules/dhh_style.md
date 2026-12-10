# コーディングスタイル（DHH / 37signals 準拠）

`bin/ci` が検査しない判断だけを書く。

- ロジックはモデルと concern に置く。コントローラーは薄く、標準 7 アクションで足りなければリソースを足す
- 新しい状態は関連レコードの有無で表す（`has_one :closure` → `joins(:closure)` / `where.missing(:closure)`）
- 認可は `User#can_administer?(resource)` のようなモデルのメソッドを `before_action` から呼ぶ
- 命名: 状態を変える操作は動詞（`feed.subscribe`）、問い合わせは述語（`entry.read?`）、concern は能力の形容詞（`Fetchable`）、スコープは業務用語（`chronologically`）。非同期版は `_later` / `_now`
- concern は 50〜150 行を目安に責務で分ける
- テストは Minitest + fixtures。fixture は最小限のデータで書く
- gem を入れる前に Rails 標準で解決できないか確かめる。150 行以内で書けるなら自前で書く
