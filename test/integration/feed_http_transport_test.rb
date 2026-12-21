require "test_helper"

class FeedHttpTransportTest < ActiveSupport::TestCase
  include HttpTestServerHelper

  RSS = <<~XML.freeze
    <?xml version="1.0" encoding="UTF-8"?>
    <rss version="2.0"><channel><title>Socket Feed</title>
      <item><guid>socket-1</guid><title>チャンクで届いた記事</title><link>https://example.com/socket-1</link></item>
    </channel></rss>
  XML

  test "fetch reads a feed split across many chunks" do
    responder = ->(client, _path, _headers) { write_chunked(client, RSS.b.scan(/.{1,7}/m), content_type: "application/rss+xml") }

    with_http_server(responder) do |server|
      feed = fetch_from(server)

      assert feed.ok?, feed.error_message
      assert_equal "チャンクで届いた記事", feed.entries.find_by!(guid: "socket-1").title
    end
  end

  test "fetch decompresses a gzip-encoded chunked feed" do
    responder = ->(client, _path, headers) do
      gzipped = headers["accept-encoding"].to_s.include?("gzip")
      body = gzipped ? gzip(RSS) : RSS
      write_chunked(client, body.b.scan(/.{1,64}/m), content_type: "application/rss+xml", extra_headers: gzipped ? { "Content-Encoding" => "gzip" } : {})
    end

    with_http_server(responder) do |server|
      feed = fetch_from(server)

      assert feed.ok?, feed.error_message
      assert feed.entries.exists?(guid: "socket-1")
    end
  end

  test "fetch records a failure when the connection drops in the middle of the body" do
    responder = ->(client, _path, _headers) { write_chunked(client, [ RSS.b[0, 80] ], content_type: "application/rss+xml", truncate: true) }

    with_http_server(responder) do |server|
      feed = fetch_from(server)

      assert feed.error?
      assert_equal "Failed to fetch feed", feed.error_message
    end
  end

  test "fetch stops reading a chunked body that grows past the size limit" do
    chunk = "x" * 1.megabyte
    responder = ->(client, _path, _headers) { write_chunked(client, Array.new(12, chunk), content_type: "application/rss+xml") }

    with_http_server(responder) do |server|
      feed = fetch_from(server)

      assert feed.error?
      assert_equal "Failed to fetch feed", feed.error_message
    end
  end

  test "autodiscovery stops reading a large chunked page and still finds the feed link" do
    head = %(<html><head><link rel="alternate" type="application/rss+xml" href="/feed.xml"></head><body>)
    filler = "<p>#{"本文" * 2_000}</p>"
    responder = ->(client, _path, _headers) { write_chunked(client, [ head, *Array.new(100, filler) ], content_type: "text/html; charset=utf-8") }

    with_http_server(responder) do |server|
      result = allow_loopback(Feed.new).discover_from(server.url("/"))

      assert_equal :html, result[:content_type]
      assert_equal [ server.url("/feed.xml") ], result[:feed_urls]
    end
  end

  test "autodiscovery stops in the middle of a chunk without misreading the rest as a chunk size" do
    page = %(<html><head><link rel="alternate" type="application/rss+xml" href="/feed.xml"></head><body>#{"x" * (Feed::Autodiscovery::MAX_HTML_PROBE_SIZE * 2)}</body></html>)
    responder = ->(client, _path, _headers) { write_chunked(client, [ page ], content_type: "text/html") }

    with_http_server(responder) do |server|
      result = allow_loopback(Feed.new).discover_from(server.url("/"))

      assert_equal [ server.url("/feed.xml") ], result[:feed_urls]
    end
  end

  test "autodiscovery treats a page that drops mid-body as unreachable rather than crashing" do
    responder = ->(client, _path, _headers) { write_chunked(client, [ "<html><head>" ], content_type: "text/html", truncate: true) }

    with_http_server(responder) do |server|
      assert_raises(*Feed::Fetching::NETWORK_ERRORS) do
        allow_loopback(Feed.new).discover_from(server.url("/"))
      end
    end
  end

  private
    def fetch_from(server)
      feed = feeds(:ruby_blog)
      feed.update_columns(url: server.url("/feed.xml"), etag: nil, last_modified: nil)
      allow_loopback(feed).fetch
      feed.reload
    end
end
