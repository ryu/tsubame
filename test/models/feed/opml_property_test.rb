require "test_helper"

class Feed::OpmlPropertyTest < ActiveSupport::TestCase
  TITLE_PARTS = [ "Ruby", "日本語のブログ", "A & B", "<script>", %("quoted"), "it's", "😀", "Tom&amp;Jerry", "  spaced  ", "100%" ].freeze

  test "exporting and importing subscriptions keeps every feed URL" do
    for_all(runs: 25) do |random|
      exporter = User.create!(email_address: "exporter#{random.rand(10**9)}@example.com")
      urls = Array.new(random.rand(1..6)) { random_url(random) }.uniq
      urls.each do |url|
        feed = Feed.find_or_create_by!(url: url) { |f| f.title = random_title(random) }
        exporter.subscriptions.create!(feed: feed, title: random.rand(2).zero? ? random_title(random) : nil)
      end

      importer = User.create!(email_address: "importer#{random.rand(10**9)}@example.com")
      result = Feed.import_from_opml(Feed.to_opml(user: exporter), user: importer)

      assert_equal urls.sort, importer.feeds.pluck(:url).sort
      assert_equal({ added: urls.size, skipped: 0 }, result)
    end
  end

  test "exported titles are the subscribers' display titles" do
    for_all(runs: 25) do |random|
      user = User.create!(email_address: "titles#{random.rand(10**9)}@example.com")
      feed = Feed.create!(url: random_url(random), title: random_title(random))
      subscription = user.subscriptions.create!(feed: feed, title: random.rand(2).zero? ? random_title(random) : nil)

      outline = REXML::Document.new(Feed.to_opml(user: user)).elements["//outline"]

      assert_equal subscription.display_title, outline.attributes["title"]
      assert_equal feed.url, outline.attributes["xmlUrl"]
    end
  end

  test "importing the same OPML twice adds nothing the second time" do
    for_all(runs: 15) do |random|
      user = User.create!(email_address: "twice#{random.rand(10**9)}@example.com")
      urls = Array.new(random.rand(1..4)) { random_url(random) }.uniq
      opml = %(<?xml version="1.0"?><opml version="1.0"><body>#{urls.map { |url| %(<outline text="t" xmlUrl="#{ERB::Util.h(url)}"/>) }.join}</body></opml>)

      Feed.import_from_opml(opml, user: user)

      assert_equal({ added: 0, skipped: urls.size }, Feed.import_from_opml(opml, user: user))
    end
  end

  private
    def random_title(random)
      Array.new(random.rand(1..3)) { TITLE_PARTS.sample(random: random) }.join(" ")
    end

    def random_url(random)
      query = random.rand(3).zero? ? "?a=1&b=#{random.rand(9)}" : ""
      "https://feeds#{random.rand(10**6)}.example.com/#{%w[ rss feed atom.xml ].sample(random: random)}#{query}"
    end
end
