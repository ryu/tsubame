require "test_helper"

class SsrfSpecialPurposeProbeTest < ActiveSupport::TestCase
  BLOCKED_LITERALS = %w[ 100.64.0.1 100.127.255.254 198.18.0.1 198.19.255.254 198.51.100.7 203.0.113.9 192.0.2.1 224.0.0.251 239.1.2.3 240.0.0.1 255.255.255.255 ].freeze
  ALLOWED_LITERALS = %w[ 100.63.255.255 100.128.0.1 198.17.255.255 198.20.0.1 192.0.3.1 223.255.255.255 8.8.8.8 ].freeze
  BLOCKED_RESOLUTIONS = %w[ ::ffff:127.0.0.1 ::ffff:10.1.2.3 ::ffff:169.254.169.254 ::ffff:100.64.0.1 64:ff9b::a00:1 2002:7f00:1::1 2001:db8::5 ff02::1 :: ].freeze
  ALLOWED_RESOLUTIONS = %w[ ::ffff:93.184.216.34 2606:4700:4700::1111 ].freeze
  RSS = %(<?xml version="1.0"?><rss version="2.0"><channel><title>t</title><link>https://probe.example.com/</link><description>d</description></channel></rss>).freeze

  test "validation rejects special-purpose IPv4 literals" do
    accepted = BLOCKED_LITERALS.select { |ip| Feed.new(url: "http://#{ip}/feed.xml").tap(&:valid?).errors[:url].none? { |message| message.include?("private") } }

    assert_empty accepted
  end

  test "validation accepts public IPv4 literals next to the special-purpose ranges" do
    rejected = ALLOWED_LITERALS.select { |ip| Feed.new(url: "http://#{ip}/feed.xml").tap(&:valid?).errors[:url].any? }

    assert_empty rejected
  end

  test "fetching never connects to hosts that resolve to special-purpose addresses" do
    connected = BLOCKED_RESOLUTIONS.select { |address| connects_when_resolved_to?(address) }

    assert_empty connected
  end

  test "fetching still connects to hosts that resolve to public addresses" do
    refused = ALLOWED_RESOLUTIONS.reject { |address| connects_when_resolved_to?(address) }

    assert_empty refused
  end

  private
    def connects_when_resolved_to?(address)
      WebMock.reset!
      url = "https://probe.example.com/#{address.delete(":.")}.xml"
      stub_request(:get, url).to_return(status: 200, body: RSS, headers: { "Content-Type" => "application/rss+xml" })
      feed = Feed.create!(url: url)
      original = Resolv.method(:getaddress)
      Resolv.define_singleton_method(:getaddress) { |name| name == "probe.example.com" ? address : original.call(name) }
      begin
        feed.fetch
      ensure
        Resolv.define_singleton_method(:getaddress, original)
      end
      WebMock::RequestRegistry.instance.times_executed(WebMock::RequestPattern.new(:get, url)).positive?
    end
end
