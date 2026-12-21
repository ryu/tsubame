require "test_helper"
require "rubocop"
Dir[Rails.root.join("lib/rubocop/cop/tsubame/*.rb")].each { |path| require path }

class TsubameCopsTest < ActiveSupport::TestCase
  test "NoStringRaise flags string raises but not error classes" do
    assert_equal 2, offenses(RuboCop::Cop::Tsubame::NoStringRaise, <<~RUBY).size
      raise "Too many redirects"
      fail "broken \#{id}"
      raise Feed::FetchError, "Too many redirects"
      raise
    RUBY
  end

  test "NoBroadRescue flags bare and catch-all rescues" do
    assert_equal 4, offenses(RuboCop::Cop::Tsubame::NoBroadRescue, <<~RUBY).size
      begin; work; rescue; end
      begin; work; rescue => e; end
      begin; work; rescue Net::OpenTimeout, RuntimeError; end
      begin; work; rescue ::StandardError; end
      begin; work; rescue Feed::FetchError, *NETWORK_ERRORS => e; end
    RUBY
  end

  test "BulkWrite flags callback-skipping writes" do
    assert_equal 3, offenses(RuboCop::Cop::Tsubame::BulkWrite, <<~RUBY).size
      Entry.where(id: ids).delete_all
      update_column(:title, title)
      UserEntryState.upsert_all(records, unique_by: [ :user_id, :entry_id ])
      Entry.where(id: ids).destroy_all
    RUBY
  end

  test "ScopedLookup flags unscoped lookups of per-user records" do
    assert_equal 4, offenses(RuboCop::Cop::Tsubame::ScopedLookup, <<~RUBY, path: "app/controllers/example_controller.rb").size
      Entry.find(params[:id])
      Subscription.find_by(feed_id: params[:id])
      ::Folder.where(id: params[:id])
      Feed.find(params[:feed_id])
      Feed.find_by(url: url)
      Current.user.entries.find(params[:id])
    RUBY
  end

  test "NetworkErrors flags hand-written lists of connection failures" do
    assert_equal 5, offenses(RuboCop::Cop::Tsubame::NetworkErrors, <<~RUBY).size
      CONNECTION_ERRORS = [ Net::OpenTimeout, Errno::ECONNREFUSED, Errno::EHOSTUNREACH ].freeze
      UNREACHABLE_ERRORS = [ Net::ReadTimeout, Errno::ECONNRESET ]
      NETWORK_ERRORS = [ Net::OpenTimeout, OpenSSL::SSL::SSLError, EOFError, Errno::ECONNREFUSED ].freeze
      begin; discover; rescue Net::OpenTimeout, Errno::ECONNREFUSED => e; end
      begin; discover; rescue ::OpenSSL::SSL::SSLError; end
      begin; discover; rescue Feed::SsrfError, EOFError, Errno::ECONNRESET; end
      begin; discover; rescue *Feed::Fetching::NETWORK_ERRORS => e; end
      begin; fetch; rescue Net::OpenTimeout, Net::ReadTimeout => e; end
      begin; resolve; rescue Resolv::ResolvError, SocketError; end
    RUBY
  end

  test "OutboundHttp flags connections opened outside build_http" do
    assert_equal 5, offenses(RuboCop::Cop::Tsubame::OutboundHttp, <<~RUBY).size
      def fetch(uri) = Net::HTTP.get_response(uri)
      def probe(uri) = Net::HTTP.start(uri.host, uri.port) { |http| http.head("/") }
      def read(url) = URI.open(url).read
      require "open-uri"
      def client = Faraday.new(url: "https://example.com")
      def build_http(uri, resolved_ip) = Net::HTTP.new(uri.host, uri.port)
      def request(uri) = Net::HTTP::Get.new(uri)
      def ok?(response) = response.is_a?(Net::HTTPSuccess)
    RUBY
  end

  test "RenderStatus flags templates rendered from write actions without a status" do
    result = offenses(RuboCop::Cop::Tsubame::RenderStatus, <<~RUBY, path: "app/controllers/example_controller.rb")
      class ExampleController
        def new = render(:new)
        def create
          render :select
        end
        def update
          render :edit, status: :unprocessable_entity
        end
        def destroy
          render turbo_stream: turbo_stream.refresh
        end
      end
    RUBY

    assert_equal [ 4 ], result.map(&:line)
  end

  test "the fetch code before typed errors would have been flagged" do
    source = `git -C #{Rails.root} show 3e08c23:app/models/feed/fetching.rb 2>/dev/null`
    skip "history not available" if source.empty?

    assert_equal 4, offenses(RuboCop::Cop::Tsubame::NoStringRaise, source).size
    assert_equal 1, offenses(RuboCop::Cop::Tsubame::NoBroadRescue, source).size
  end

  private
    def offenses(cop_class, source, path: "app/models/example.rb")
      config = RuboCop::Config.new({ "AllCops" => { "TargetRubyVersion" => 3.4 }, cop_class.cop_name => { "Enabled" => true } }, Rails.root.join(".rubocop.yml").to_s)
      processed = RuboCop::ProcessedSource.new(source, 3.4, path)
      RuboCop::Cop::Team.mobilize([ cop_class ], config, raise_error: true).investigate(processed).offenses
    end
end
