# 0019. エージェント向けの規約は本文でなく検査に置く

- 状態: 採用
- 記録日: 2026-12-10

## 背景

CLAUDE.md・`.claude/rules/dhh_style.md`・`/delete-comment` スキル・設計ドキュメントに規約を書いていたが、既存コードがその本文と食い違っていた（boolean の `pinned`、`entries#pinned` など）。本文は守られる保証がなく、ドキュメントも古くなっていた（`fetch_interval_minutes` の既定値など）。

## 決定

- 機械的に判定できる規約は `test/conventions/`・`lib/rubocop/cop/tsubame/`・`bin/lint-comments` に置き、`bin/ci` で落とす。既存の違反は許可リストに載せ、増やさない。cop は `test/lint/tsubame_cops_test.rb` で、違反を検出できることを確かめる
- エージェントが変更を残したまま終わるときは、`.claude/settings.json` の Stop フック（`bin/agent-stop-check`）が lint と unit テスト（約 2 秒）を回し、失敗したら止める
- 本文の指示は、アブレーション評価（ブラインド採点、条件ごとに 3 回）で中央値が 2 点以上改善したものだけを残す。2026-12-10 の評価では、dhh_style.md・`/delete-comment`・ドメイン前提の各層が、いずれも基準に届かなかったので削除し、CLAUDE.md は 2 行にした
- 2026-12-21 の評価（unreachable-site と ssrf-special-purpose、各条件 3 回、`script/history_replay/`）では、全テキスト・ADR のみ・CLAUDE.md のみの中央値の差がどれも 2 点未満だったので、CLAUDE.md も削除した。「コミット前に `bin/ci`」は、`git commit` の前に `bin/ci` を走らせる PreToolUse フック（`bin/agent-commit-check`）に置き換えた。README・`docs/backup.md`・`docs/deployment.md` は一度も開かれなかった

## 結果

- 規約を足したくなったら、まず検査として書けないかを考える。本文として足すなら、同じ手順で評価してから足す
- ADR は本文の指示ではなく判断の記録として残す。評価では、ADR がない条件でも `bin/lint-comments` のメッセージから `docs/adr/` にたどり着いていた。2026-12-21 の評価でも、ADR を開かなかった実行が満点を取っており、効果は確かめられなかった
- 評価で繰り返し出た失敗（ネットワーク例外の一覧を作り直して TLS や EOF を漏らす）は、`Tsubame/NetworkErrors` cop にした
- 人が訂正した誤りも、同じ手順で検査にする。`git add <パス> && git commit` で、前にステージしていた別のファイルまでコミットした件は、`bin/agent-commit-check` がそのコミットを止めるようにした（`test/lint/agent_commit_check_test.rb`）
- cop が本当に効いているかは、`test/lint/tsubame_cops_config_test.rb` が `.rubocop.yml` と実際のパスを通して確かめる。コード片だけの cop テストでは、`Include`・`Exclude`・`require` の設定ミスに気づけないため
