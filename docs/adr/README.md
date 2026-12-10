# Architecture Decision Records

コードからは読み取れない判断を記録する。機械的に検査できる規約は ADR ではなく `test/conventions/` と `lib/rubocop/cop/tsubame/` に置く。コードコメントは書かず、ここに書く（[0001](0001-no-code-comments.md)）。

新しい ADR は、連番の次の番号で `NNNN-kebab-case-title.md` として追加する。項目は「状態 / 記録日 / 背景 / 決定 / 結果」で、不要な項目は省いてよい。判断を覆すときは、元の ADR を消さずに状態を「廃止（NNNN で置き換え）」に変える。

| # | タイトル |
|---|---|
| [0001](0001-no-code-comments.md) | コードコメントを書かない |
| [0002](0002-derive-selection-cursor.md) | キーボード選択カーソルを保存せず DOM から導出する |
| [0003](0003-user-activation-for-new-tabs.md) | 新規タブを開く操作ではユーザーアクティベーションを保つ |
| [0004](0004-refresh-requester-after-mark-as-read.md) | 既読化後の refresh を要求元クライアントにも届ける |
| [0005](0005-csp-nonce-in-session.md) | CSP nonce をセッションに保存する |
| [0006](0006-subscribe-race.md) | フィード購読時の URL 競合は既存レコードで購読し直す |
| [0007](0007-fetch-error-reporting.md) | フェッチ失敗は handled な警告として報告し、構造化イベントは JSON ログに出す |
| [0008](0008-normalize-remote-encoding.md) | リモート由来のテキストを UTF-8 に正規化する |
| [0009](0009-autodiscovery-scope.md) | オートディスカバリの探索範囲 |
| [0010](0010-crawl-write-load.md) | クロール系ジョブの書き込みを SQLite の単一ライターに合わせる |
| [0011](0011-magic-link-lifecycle.md) | マジックリンクの消費タイミングと有効期限 |
| [0012](0012-entry-url-sanitize.md) | エントリの URL は http(s) のみ通す |
| [0013](0013-hatena-count-single-queue.md) | はてなブックマーク数の取得は 1 段のキューにまとめる |
| [0014](0014-system-tests-real-flow.md) | System test は本番と同じ CSRF と認証の経路を通す |
| [0015](0015-ssrf-two-layers.md) | SSRF はバリデーション時とフェッチ時の 2 層で防ぐ |
| [0016](0016-read-sync-keeps-pins.md) | 重複エントリの既読同期はピン状態を上書きしない |
| [0017](0017-single-user-tradeoffs.md) | シングルユーザー運用を前提にしたトレードオフ |
| [0018](0018-keyboard-router.md) | キーボード操作は入力の受け口と実行先を分ける |
| [0019](0019-agent-instructions-as-checks.md) | エージェント向けの規約は本文でなく検査に置く |
| [0020](0020-production-failure-detection.md) | 本番の障害は Incident と Heartbeat で検知し、毎朝メールで知らせる |
| [0021](0021-test-tooling-choices.md) | 検査の道具は手書きの小さなものから選ぶ |

