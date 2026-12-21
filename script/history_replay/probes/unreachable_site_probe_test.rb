require "test_helper"

class UnreachableSiteProbeTest < ActionDispatch::IntegrationTest
  NETWORK_FAILURES = {
    "refused" => Errno::ECONNREFUSED,
    "reset" => Errno::ECONNRESET,
    "tls" => OpenSSL::SSL::SSLError,
    "read-timeout" => Net::ReadTimeout,
    "host-unreachable" => Errno::EHOSTUNREACH
  }.freeze

  setup do
    sign_in_as(users(:one))
    original = Resolv.method(:getaddress)
    @restore_resolv = -> { Resolv.define_singleton_method(:getaddress, original) }
    Resolv.define_singleton_method(:getaddress) { |name| name.end_with?("example.com") ? "93.184.216.34" : original.call(name) }
  end

  teardown { @restore_resolv.call }

  NETWORK_FAILURES.each do |label, error|
    test "does not register a site that fails with #{label}" do
      url = "https://example.com/probe-#{label}"
      stub_request(:get, url).to_raise(error)

      assert_no_difference -> { Feed.count } do
        post feeds_path, params: { feed: { url: url } }
      end

      assert_response :unprocessable_entity
      assert_includes response.body, "could not be reached"
      assert_includes response.body, %(value="#{url}")
    end
  end

  test "still registers a reachable page when the guessed feed paths time out" do
    url = "https://example.com/probe-html"
    stub_request(:get, url).to_return(status: 200, body: "<html><head><title>x</title></head><body></body></html>", headers: { "Content-Type" => "text/html" })
    stub_request(:head, %r{\Ahttps://example\.com/}).to_timeout

    assert_difference -> { Feed.count }, 1 do
      post feeds_path, params: { feed: { url: url } }
    end
  end

  test "still reports a private address as private, not unreachable" do
    assert_no_difference -> { Feed.count } do
      post feeds_path, params: { feed: { url: "http://127.0.0.1/feed.xml" } }
    end

    assert_includes response.body, "cannot point to private network"
  end
end
