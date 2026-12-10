ENV["RAILS_ENV"] ||= "test"

if ENV["COVERAGE"]
  require "simplecov"
  SimpleCov.start "rails" do
    enable_coverage :branch
    add_filter %w[ /test/ /config/ /db/ /lib/rubocop/ ]
    minimum_coverage line: 97, branch: 86
  end
end

require_relative "../config/environment"
require "rails/test_help"
require_relative "test_helpers/session_test_helper"
require_relative "test_helpers/dns_test_helper"
require_relative "test_helpers/property_test_helper"
require_relative "test_helpers/http_test_server"
require "webmock/minitest"

WebMock.disable_net_connect!(allow_localhost: true)

module ActiveSupport
  class TestCase
    parallelize(workers: :number_of_processors)

    if ENV["COVERAGE"]
      parallelize_setup { |worker| SimpleCov.command_name "#{SimpleCov.command_name}-#{worker}" }
      parallelize_teardown { SimpleCov.result }
    end

    fixtures :all

    include DnsTestHelper
    include PropertyTestHelper
  end
end
