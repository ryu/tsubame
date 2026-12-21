require "test_helper"
require "rubocop"

class TsubameCopsConfigTest < ActiveSupport::TestCase
  COP_DIR = Rails.root.join("lib/rubocop/cop/tsubame")
  SAMPLES = {
    "Tsubame/BulkWrite" => [ "app/models/feed.rb", "Entry.where(id: 1).delete_all" ],
    "Tsubame/NetworkErrors" => [ "app/models/feed/autodiscovery.rb", "ERRORS = [ Errno::ECONNREFUSED ].freeze" ],
    "Tsubame/NoBroadRescue" => [ "app/models/feed.rb", "begin; work; rescue => e; end" ],
    "Tsubame/NoStringRaise" => [ "app/models/feed.rb", %(raise "boom") ],
    "Tsubame/OutboundHttp" => [ "app/models/feed/autodiscovery.rb", "def probe(uri) = Net::HTTP.get_response(uri)" ],
    "Tsubame/PreferEmptyCase" => [ "app/models/feed.rb", "if a\n  1\nelsif b\n  2\nend" ],
    "Tsubame/RenderStatus" => [ "app/controllers/feeds_controller.rb", "def create\n  render :new\nend" ],
    "Tsubame/ScopedLookup" => [ "app/controllers/entries_controller.rb", "Entry.find(params[:id])" ],
    "Tsubame/SpaceInsidePercentArrayBrackets" => [ "app/models/feed.rb", "X = %w[a b]" ]
  }.freeze

  test "every cop in lib/rubocop/cop/tsubame is required and enabled by .rubocop.yml" do
    config = YAML.load_file(Rails.root.join(".rubocop.yml"))
    files = COP_DIR.glob("*.rb").map { |path| "./#{path.relative_path_from(Rails.root).sub_ext("")}" }.sort
    names = files.map { |file| "Tsubame/#{File.basename(file).camelize}" }

    assert_equal files, config.fetch("require").grep(%r{/cop/tsubame/}).sort, "Add each cop to require: in .rubocop.yml"
    assert_empty names.reject { |name| config.dig(name, "Enabled") }, "Enable each cop in .rubocop.yml"
    assert_equal names.sort, SAMPLES.keys.sort, "Give each cop a sample violation and a path it is meant to check"
  end

  test "each cop flags its sample at a real path through .rubocop.yml" do
    silent = SAMPLES.reject { |name, (path, source)| offenses_through_config(name, path, source).any? }

    assert_empty silent.keys, "These cops do not run on the paths they are meant to check: fix Include/Exclude in .rubocop.yml"
  end

  test "the config check honors Include, so a silent cop is not hidden by the test itself" do
    assert_empty offenses_through_config("Tsubame/ScopedLookup", "app/models/feed.rb", "Entry.find(params[:id])")
  end

  private
    def offenses_through_config(name, path, source)
      file = Rails.root.join(path).to_s
      store = RuboCop::ConfigStore.new
      store.options_config = Rails.root.join(".rubocop.yml").to_s
      config = store.for_file(file)
      cop = RuboCop::Cop::Registry.global.find_by_cop_name(name)
      processed = RuboCop::ProcessedSource.new(source, config.target_ruby_version, file)
      RuboCop::Cop::Team.mobilize([ cop ], config, raise_error: true).investigate(processed).offenses.select { |offense| offense.cop_name == name }
    end
end
