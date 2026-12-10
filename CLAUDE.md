# Tsubame - Feed Reader

Fastladder 互換のフィードリーダー。Ruby 4.0 / Rails 8.1 / SQLite3 / Hotwire / Kamal。

機械的に検査できる規約は `test/conventions/`・`lib/rubocop/cop/tsubame/`・`bin/lint-comments` にあり、`bin/ci` が落とす。ここには検査できない判断だけを書く。

- **シングルユーザー優先**: データモデルは複数ユーザーを許容するが、トレードオフはシングルユーザー運用を優先して選ぶ（[ADR 0017](docs/adr/0017-single-user-tradeoffs.md)）
- **ユーザー固有の状態**: Feed / Entry は全ユーザーで共有する。ユーザーごとの情報は `Subscription` か `UserEntryState` に置く
- **判断の記録**: コードから読み取れない「なぜ」はコメントでなく [docs/adr/](docs/adr/README.md) に書く。既存の判断は変更前にそこで確かめる

コーディングスタイルは `.claude/rules/dhh_style.md`。

## 開発コマンド

```bash
bin/setup        # 初期セットアップ
bin/ci           # rubocop / lint-comments / 監査 / テスト / system test。コミット前に全パスさせる
bin/rails test test/models/feed_test.rb
```
