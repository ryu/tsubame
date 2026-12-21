# 0015. SSRF はバリデーション時とフェッチ時の 2 層で防ぐ

- 状態: 採用
- 記録日: 2026-12-10（元: `docs/feed_crawling.md`）

## 決定

- バリデーション時: URL のホストが IP リテラル（IPv4 / IPv6）で、`BLOCKED_IP_RANGES` に入るものを拒否する。公開アドレスの IP リテラルは通す
- フェッチ時: ホスト名を名前解決し、`BLOCKED_IP_RANGES` に入れば `Feed::SsrfError` を投げる。リダイレクト先も同じ検査を通す
- `BLOCKED_IP_RANGES` は IANA の特殊用途アドレス（プライベート・ループバック・リンクローカル・CGNAT・文書用・マルチキャスト・予約・NAT64・6to4・Teredo）を網羅する。IPv4 射影 / 互換の IPv6（`::ffff:127.0.0.1` など）は IPv4 に戻してから判定する。`IPAddr#include?` はアドレスファミリーが違うと常に false を返すため、戻さないとすり抜ける

バリデーションだけでは、公開ホスト名が内部 IP に解決される場合や、リダイレクトで内部に向けられる場合を防げない。フェッチ時だけにすると、明らかに不正な URL が保存されてしまう。外部への接続は `Feed::Fetching#build_http(uri, resolved_ip)` だけで開き、`resolved_ip` は `validate_url_safety!` から得る。それ以外の場所で `Net::HTTP` や HTTP クライアントを使うと、`Tsubame/OutboundHttp` cop が落とす。

## 検査

`test/models/feed/ssrf_protection_test.rb` が、特殊用途アドレスの一覧と、`IPAddr#private?` / `#loopback?` / `#link_local?` との差分（ランダムに 5,000 件）を検査する。帯域を足すときは、まずこの一覧に足す。
