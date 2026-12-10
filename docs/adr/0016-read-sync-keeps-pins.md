# 0016. 重複エントリの既読同期はピン状態を上書きしない

- 状態: 採用
- 記録日: 2026-12-10（元: `docs/entry_dedup_design.md`）

## 背景

同じ記事が複数のフィードに載ることがある。正規化した URL（`entries.content_url`）が同じエントリを重複とみなし、1 件を既読にしたら残りも既読にする。

## 決定

- 同期するのは既読だけで、ピンは各エントリで独立させる
- 同期は `UserEntryState.upsert_all(..., update_only: %i[ read_at updated_at ])` で行い、既存行の `pinned` を書き換えない
- 未読数の集計（`with_unread_count`）は変えず、重複側にも `UserEntryState` を作ることで正しい数を返す。購読していないフィードのエントリにも行ができるが、集計は購読フィードだけを数えるので表示には影響しない
