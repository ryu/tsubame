require "test_helper"

class EntryUrlPropertyTest < ActiveSupport::TestCase
  HOSTS = %w[ example.com blog.example.jp xn--eckwd4c7c.xn--zckzah sub.domain.example.org:8080 ].freeze
  SEGMENTS = %w[ a b posts 2026 12 %E6%97%A5%E6%9C%AC index.html feed ~user a-b_c ].freeze
  KEEP_KEYS = %w[ id page q ref sort lang ].freeze
  TRACKING_KEYS = %w[ utm_source utm_medium UTM_Campaign utm_ fbclid FBCLID gclid ].freeze
  VALUES = [ "1", "abc", "日本語", "a b", "a+b", "x=y", "", "%2F" ].freeze

  test "normalizing twice gives the same URL as normalizing once" do
    for_all(runs: 300) do |random|
      url = random_url(random)
      once = Entry.normalize_url(url)

      assert_equal once, Entry.normalize_url(once), "not idempotent for #{url}"
    end
  end

  test "tracking parameters and fragments never change the normalized URL" do
    for_all(runs: 300) do |random|
      url = random_url(random, tracking: false, fragment: false)
      noisy = add_noise(url, random)

      assert_equal Entry.normalize_url(url), Entry.normalize_url(noisy), "#{noisy} should normalize like #{url}"
    end
  end

  test "only http and https URLs normalize to a value" do
    for_all(runs: 100) do |random|
      path = "/#{SEGMENTS.sample(random: random)}"
      scheme = %w[ javascript data ftp file mailto ].sample(random: random)

      assert_nil Entry.normalize_url("#{scheme}://#{HOSTS.sample(random: random)}#{path}")
      assert Entry.normalize_url("https://#{HOSTS.sample(random: random)}#{path}")
    end
  end

  private
    def random_url(random, tracking: true, fragment: true)
      keys = KEEP_KEYS + (tracking ? TRACKING_KEYS : [])
      path = Array.new(random.rand(0..3)) { SEGMENTS.sample(random: random) }.join("/")
      path = "/#{path}#{random.rand(2).zero? ? "/" : ""}"
      params = Array.new(random.rand(0..3)) { [ keys.sample(random: random), VALUES.sample(random: random) ] }
      query = params.empty? ? "" : "?#{URI.encode_www_form(params)}"
      hash = fragment && random.rand(3).zero? ? "#section-#{random.rand(9)}" : ""
      "#{%w[ http https ].sample(random: random)}://#{HOSTS.sample(random: random)}#{path}#{query}#{hash}"
    end

    def add_noise(url, random)
      uri = URI.parse(url)
      params = uri.query ? URI.decode_www_form(uri.query) : []
      noise = Array.new(random.rand(1..3)) { [ TRACKING_KEYS.sample(random: random), VALUES.sample(random: random) ] }
      mixed = noise.reduce(params) { |list, pair| list.dup.insert(random.rand(0..list.size), pair) }
      uri.query = URI.encode_www_form(mixed)
      uri.fragment = "noise#{random.rand(99)}"
      uri.to_s
    end
end
