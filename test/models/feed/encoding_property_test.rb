require "test_helper"

class Feed::EncodingPropertyTest < ActiveSupport::TestCase
  JAPANESE = "あいうえおかきくけこアイウエオカキクケコ日本語漢字新着記事更新情報東京大阪ー・「」、。".chars.freeze
  ASCII = [ *"a".."z", *"A".."Z", *"0".."9", " ", "-", "!", "?", "'" ].freeze
  ENCODINGS = %w[ UTF-8 Shift_JIS EUC-JP ISO-2022-JP Windows-31J ].freeze
  DECLARATIONS = %i[ header xml both header_overrides_wrong_xml ].freeze

  setup { @feed = feeds(:ruby_blog) }

  test "titles survive any supported encoding and declaration" do
    for_all(runs: 60) do |random|
      title = random_title(random)
      encoding = ENCODINGS.sample(random: random)
      declaration = DECLARATIONS.sample(random: random)
      guid = "encoding-#{random.rand(10**12)}"

      serve(title, guid, encoding, declaration)
      @feed.fetch

      entry = @feed.entries.find_by(guid: guid)
      assert entry, "no entry imported for #{encoding} declared by #{declaration} (#{@feed.reload.error_message})"
      assert_equal title, entry.title, "#{encoding} declared by #{declaration}"
      assert_equal Encoding::UTF_8, entry.title.encoding
    end
  end

  test "undeclared UTF-8 and ASCII bodies are read as UTF-8" do
    for_all(runs: 30) do |random|
      title = random_title(random)
      guid = "undeclared-#{random.rand(10**12)}"
      body = rss(title, guid, xml_encoding: nil).b

      stub_request(:get, @feed.url).to_return(status: 200, body: body, headers: { "Content-Type" => "application/rss+xml" })
      @feed.fetch

      assert_equal title, @feed.entries.find_by(guid: guid)&.title
    end
  end

  test "an unknown charset never crashes the fetch" do
    for_all(runs: 20) do |random|
      charset = %w[ x-unknown utf-9 latin-99 ].sample(random: random) + random.rand(99).to_s
      stub_request(:get, @feed.url).to_return(status: 200, body: rss("Plain", "unknown-#{charset}", xml_encoding: charset), headers: { "Content-Type" => "application/rss+xml; charset=#{charset}" })

      @feed.fetch

      assert @feed.reload.ok?, "#{charset}: #{@feed.error_message}"
    end
  end

  private
    def random_title(random)
      pool = random.rand(2).zero? ? JAPANESE : JAPANESE + ASCII
      Array.new(random.rand(1..30)) { pool.sample(random: random) }.join.strip.presence || "記事"
    end

    def serve(title, guid, encoding, declaration)
      xml_encoding = { header: nil, xml: encoding, both: encoding, header_overrides_wrong_xml: "UTF-8" }.fetch(declaration)
      header_charset = { header: encoding, xml: nil, both: encoding, header_overrides_wrong_xml: encoding }.fetch(declaration)
      content_type = [ "application/rss+xml", header_charset && "charset=#{header_charset}" ].compact.join("; ")
      body = rss(title, guid, xml_encoding: xml_encoding).encode(encoding)

      stub_request(:get, @feed.url).to_return(status: 200, body: body.b, headers: { "Content-Type" => content_type })
    end

    def rss(title, guid, xml_encoding:)
      declaration = xml_encoding ? %(<?xml version="1.0" encoding="#{xml_encoding}"?>) : %(<?xml version="1.0"?>)
      <<~XML
        #{declaration}
        <rss version="2.0"><channel><title>Feed</title>
          <item><guid>#{guid}</guid><title>#{title}</title><link>https://example.com/#{guid}</link></item>
        </channel></rss>
      XML
    end
end
