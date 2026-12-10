# Tsubame

Fastladder 互換のパーソナルフィードリーダー。セルフホスト型で、データモデルは複数ユーザーに対応しているが、設計判断は 1 人での運用を優先している（[ADR 0017](docs/adr/0017-single-user-tradeoffs.md)）。

## 主な機能

- 3 ペイン UI（フィード一覧 / エントリ一覧 / エントリ本文）
- Fastladder 互換キーボードショートカット（j/k/s/a/v/p/o/r/Shift+A）
- OPML インポート・エクスポート
- 定期フィードクロール（RSS 2.0 / Atom / RDF 対応）
- エントリの既読管理・ピン留め
- モバイル対応・ダークモード対応
- パスワードレス認証（マジックリンク）

## 動作要件

- Ruby 4.0+
- SQLite3

## セットアップ

```bash
git clone https://github.com/ryu/tsubame.git
cd tsubame
bin/setup
```

初回ユーザーを作成:

```bash
TSUBAME_EMAIL=you@example.com bin/rails db:seed
```

開発サーバーを起動:

```bash
bin/dev
```

http://localhost:3000 にアクセスし、メールアドレスを入力するとログインリンクが届きます。

### メール送信の設定（本番環境）

[Resend](https://resend.com) を使用します。API キーを取得後、credentials に設定してください:

```bash
VISUAL="nvim" bin/rails credentials:edit
```

```yaml
resend:
  api_key: re_xxxxxxxxxx
```

## 開発コマンド

```bash
bin/dev          # 開発サーバー起動
bin/ci           # CI (rubocop, security audit, テスト)
bin/rails test   # テストのみ
bin/rubocop      # Lint のみ
COVERAGE=1 bin/rails test                          # カバレッジ付き（下限は test/test_helper.rb）
SYSTEM_TEST_BROWSER=safari bin/rails test:system   # Safari で System test（ADR 0014）
bin/container-smoke                                # 本番イメージを空のボリュームで起動して確かめる（Docker が必要）
script/mutation_sample/run                         # 手書きの変異がテストで検出されるか（ADR 0021）
script/history_replay/run validate                 # 過去バグの再現評価の準備確認（script/history_replay/README.md）
```

## デプロイ

Kamal 2 を使った Docker デプロイに対応。詳細は [docs/deployment.md](docs/deployment.md) を参照。

```bash
kamal deploy
```

## 技術スタック

- Ruby 4.0.10 / Rails 8.1 / SQLite3
- Hotwire (Turbo + Stimulus) + Vanilla CSS
- Solid Queue (バックグラウンドジョブ)
- Kamal 2 (デプロイ)

## ドキュメント

- [docs/adr/](docs/adr/README.md) — 設計判断の記録（ADR）
- [docs/deployment.md](docs/deployment.md) — デプロイ手順
- [docs/backup.md](docs/backup.md) — バックアップ手順

## ライセンス

[MIT License](LICENSE)
