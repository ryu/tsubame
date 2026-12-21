# 0020. 本番の障害は Incident と Heartbeat で検知し、毎朝メールで知らせる

- 状態: 採用
- 記録日: 2026-12-10

## 背景

`CleanupEntriesJob` は、2026-03-15 の複数ユーザー化（`37664ef`）から、既読のエントリを消すたびに外部キー違反で落ちていた。Solid Queue は失敗したジョブを `Rails.error.report(handled: false)` で報告するが、`Rails.error` の購読者が 1 つもなく、`/jobs` を開かない限り誰も気づけなかった。

## 決定

- `Incident::Recorder` を `Rails.error` に購読させ、handled でない例外（失敗したジョブ、リクエスト中の例外）を `incidents` に記録する。handled な警告（フェッチ失敗など）はログにだけ出す
- 定期処理は成功するたびに `Heartbeat.beat(name)` を記録する。期待する間隔は `Heartbeat::EXPECTED_INTERVALS` に書く。バックアップはホストの cron で動くので、`scripts/backup-db.sh` が最後に `bin/rails runner` で記録する
- `HealthReportJob` が毎朝、前回の報告以降の Incident、止まった定期処理、購読中フィードの半数以上のエラーを集め、問題があれば管理者にメールする。何もなければ送らない
- 外部の監視サービスは使わない。メールは既存の Resend を使う

## 結果

- `config/recurring.yml` の定期処理が `Heartbeat::EXPECTED_INTERVALS` にあるハートビートを記録することは、`test/conventions/adr_invariants_test.rb` が検査する。`fetch_feeds` はまだ記録しておらず、`HEARTBEAT_DEBT` に載っている
- アプリ全体が止まっているときは、このメールも届かない。外形監視（`/up`）は別に必要
