# マジックリンク認証: 未着手の作業

設計判断は [ADR 0011](adr/0011-magic-link-lifecycle.md)、実装は `MagicLink` / `SessionsController` / `MagicLinkConsumptionsController` を参照。GitHub Issue に移したらこのファイルは消す。

### 1. `MagicLinkMailer` の単体テスト追加（優先度: 中）

`test/mailers/magic_link_mailer_test.rb` を追加し、本文に確認ページの URL が含まれること、件名と宛先が正しいことを確認する。

### 2. `find_by_token` のリネーム検討（優先度: 低）

`MagicLink.find_by_token` は Rails の動的ファインダ（`find_by_カラム名`）と名前が紛らわしい。クラスメソッドで明示的に定義しているので、動作には問題はない。

候補名: `authenticate_by_token`、`valid_for`

### 3. メーラー設定の環境変数化（優先度: 低）

`ApplicationMailer` の `from` がドメインの直書きで、開発環境でも同じドメインが使われる。`ENV.fetch("MAIL_FROM", ...)` にすれば、環境ごとに切り替えられる。

### 4. メール配送失敗の検知（優先度: 低）

`deliver_later` なので、Resend 側が障害を起こしてもログイン画面は「送信しました」と表示する。ユーザー列挙対策のため、画面表示はこのままでよい。ただし、ジョブの失敗を運用側で気付ける手段（Mission Control の失敗ジョブ確認など）を決めておく。
