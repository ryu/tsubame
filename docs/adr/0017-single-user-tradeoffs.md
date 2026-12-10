# 0017. シングルユーザー運用を前提にしたトレードオフ

- 状態: 採用
- 記録日: 2026-12-10（元: `docs/architecture.md`）

## 決定

データモデル（User / Subscription / UserEntryState / Admin）は複数ユーザーを許容するが、設計判断はシングルユーザー運用を優先する。次のことは既知のトレードオフとして受け入れる。

- `feeds.fetch_interval_minutes` はグローバル設定で、購読者ごとには変えられない
- ピン留めされたエントリは保持期間を過ぎても削除しない（`CleanupEntriesJob`）
- SQLite の単一ライターに、クロール・既読化・削除の書き込みが集中する（[0010](0010-crawl-write-load.md)）

## 結果

複数ユーザー運用に移るときは、フェッチ間隔の Subscription への移動、未読数集計のキャッシュ、Postgres への移行を検討し直す。
