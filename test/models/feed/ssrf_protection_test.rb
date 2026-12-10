require "test_helper"

class Feed::SsrfProtectionTest < ActiveSupport::TestCase
  MUST_BLOCK = %w[
    0.0.0.0 0.255.255.255 10.0.0.1 100.64.0.1 100.127.255.254 127.0.0.1 127.255.255.255
    169.254.169.254 172.16.0.1 172.31.255.255 192.0.0.8 192.0.2.1 192.168.1.1 198.18.0.1
    198.51.100.7 203.0.113.9 224.0.0.1 239.255.255.250 240.0.0.1 255.255.255.255
    :: ::1 fc00::1 fd12:3456::1 fe80::1 ff02::1 2001:db8::1 2002:7f00:1::1 2001::1
    64:ff9b::a00:1 ::ffff:127.0.0.1 ::ffff:10.0.0.1 ::ffff:169.254.169.254 ::127.0.0.1
  ].freeze

  MUST_ALLOW = %w[
    1.1.1.1 8.8.8.8 93.184.216.34 100.63.255.255 100.128.0.1 172.15.255.255 172.32.0.1
    192.0.1.1 192.169.0.1 198.20.0.1 223.255.255.255
    2606:4700:4700::1111 2001:4860:4860::8888 ::ffff:8.8.8.8
  ].freeze

  test "blocks every special-purpose address" do
    allowed = MUST_BLOCK.reject { |ip| Feed.blocked_ip_address?(IPAddr.new(ip)) }

    assert_empty allowed
  end

  test "allows public addresses next to the blocked ranges" do
    blocked = MUST_ALLOW.select { |ip| Feed.blocked_ip_address?(IPAddr.new(ip)) }

    assert_empty blocked
  end

  test "agrees with IPAddr's own private, loopback and link-local predicates" do
    random = Random.new(ENV.fetch("PROPERTY_SEED", 1234).to_i)
    disagreements = 5_000.times.filter_map do
      ip = random_address(random)
      native = ip.ipv4_mapped? ? ip.native : ip
      reference = native.private? || native.loopback? || native.link_local?
      ip.to_s if reference && !Feed.blocked_ip_address?(ip)
    end

    assert_empty disagreements
  end

  test "rejects hosts that resolve to an IPv4-mapped loopback address at fetch time" do
    feed = Feed.new(url: "https://mapped.example.com/feed.xml")

    with_resolved_address("mapped.example.com", "::ffff:127.0.0.1") do
      assert_raises(Feed::SsrfError) { feed.send(:validate_url_safety!, URI.parse(feed.url)) }
    end
  end

  private
    def random_address(random)
      case random.rand(4)
      when 0 then IPAddr.new(random.rand(2**32), Socket::AF_INET)
      when 1 then IPAddr.new("::ffff:#{IPAddr.new(random.rand(2**32), Socket::AF_INET)}")
      when 2 then IPAddr.new([ 10, 127, 169, 172, 192 ].sample(random: random) * 2**24 + random.rand(2**24), Socket::AF_INET)
      else IPAddr.new(random.rand(2**128), Socket::AF_INET6)
      end
    end
end
