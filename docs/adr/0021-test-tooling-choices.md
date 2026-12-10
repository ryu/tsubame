# 0021. 検査の道具は手書きの小さなものから選ぶ

- 状態: 採用
- 記録日: 2026-12-10

## 背景

エージェントがミスを起こしにくくするために、プロパティテスト・状態遷移のモデルテスト・変異テスト・DB 制約を足した（調査と経緯は PR を参照）。gem を足す前に、Ruby 4.0 / Minitest 6 / SQLite / 並列テストの組み合わせで動くかを確かめた。

## 決定

- プロパティテストは gem を使わず、`test/test_helpers/property_test_helper.rb` の `for_all` で書く。乱数の種は Minitest の seed に揃え、失敗したら `PROPERTY_SEED=<種>` で再現できる。縮小（shrinking）はしない
- エントリの既読・ピン・削除は `test/models/entry_state_model_test.rb` が、インメモリのモデルと突き合わせる。既読やピンの操作、削除の条件を変えたら、このモデルも同じように変える
- 変異テストは mutant を採用しない。0.17.1 は Ruby 4.0 の構文を parser の 3.3 文法で読み、Zeitwerk が読み込む concern の変異が反映されず、本体を消しても生き残った（2026-12-10）。代わりに `script/mutation_sample/` の手書きの変異を Nightly で回す。重要な分岐を足したら、`mutations.yml` にも足す
- 外部とのやり取りは、WebMock に加えて `test/test_helpers/http_test_server.rb` の実ソケットでも確かめる。chunked・gzip・途中切断は WebMock では再現できない
- モデルの定数と同じ範囲を DB の CHECK 制約にも書く（`feeds_fetch_interval_offered` など）。定数を変えたら、制約を変えるマイグレーションが要る。食い違うと `feed_test.rb` が落ちる
- 過去のバグの再現評価は `script/history_replay/` で行う（使い方はその README）

## 結果

- Ruby 4.0 に対応した mutant が出たら、`script/mutation_sample/` からの置き換えを検討し直す
