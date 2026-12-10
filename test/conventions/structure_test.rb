require "test_helper"

class StructureTest < ActiveSupport::TestCase
  STANDARD_ACTIONS = %w[ index show new create edit update destroy ].freeze
  CUSTOM_ACTION_DEBT = %w[ entries#pinned ].freeze
  BOOLEAN_COLUMN_DEBT = %w[ user_entry_states.pinned ].freeze
  FAT_JOB_DEBT = %w[ CleanupEntriesJob ].freeze
  BANNED_GEMS = %w[
    devise pundit cancancan sidekiq redis resque view_component graphql graphql-ruby
    factory_bot factory_bot_rails rspec-core rspec-rails tailwindcss-rails
    sassc-rails dartsass-rails cssbundling-rails jsbundling-rails react-rails feedjira
  ].freeze
  BANNED_PATHS = %w[ app/services app/forms app/components app/interactors app/operations spec ].freeze
  BANNED_PINS = /\b(react|vue|preact|svelte|alpinejs|jquery)\b/
  MAX_CONCERN_LINES = 200

  setup { Rails.application.eager_load! }

  test "routes use only the seven standard actions" do
    custom = app_routes.reject { |controller, action| STANDARD_ACTIONS.include?(action) }
      .map { |controller, action| "#{controller}##{action}" } - CUSTOM_ACTION_DEBT

    assert_empty custom, "Add a new resource instead of a custom action (POST /cards/:id/closure, not POST /cards/:id/close)"
  end

  test "controllers expose only the seven standard actions" do
    extra = app_controllers.flat_map do |controller|
      (controller.action_methods.to_a - STANDARD_ACTIONS).map { |action| "#{controller.controller_path}##{action}" }
    end - CUSTOM_ACTION_DEBT

    assert_empty extra, "Make helper methods private, or move the operation into its own resource controller"
  end

  test "state is represented by records, not boolean columns" do
    booleans = connection.tables.flat_map do |table|
      connection.columns(table).select { |column| column.type == :boolean }.map { |column| "#{table}.#{column.name}" }
    end - BOOLEAN_COLUMN_DEBT

    assert_empty booleans, "Represent state with the presence of a record (has_one :closure; joins / where.missing), not a boolean column"
  end

  test "feeds and entries are shared across users" do
    assert_not_includes Feed.column_names, "user_id", "Put per-user data on Subscription"
    assert_not_includes Entry.column_names, "user_id", "Put per-user data on UserEntryState"
  end

  test "banned gems are not bundled" do
    bundled = Bundler::LockfileParser.new(Rails.root.join("Gemfile.lock").read).specs.map(&:name)

    assert_empty bundled & BANNED_GEMS, "Solve it with Rails itself, or write it in under 150 lines"
  end

  test "no service, form or component layers" do
    present = BANNED_PATHS.select { |path| Rails.root.join(path).exist? }
    preprocessed = Dir[Rails.root.join("app/**/*.{scss,sass,less}")]

    assert_empty present + preprocessed, "Put logic in models and concerns; style with native CSS"
  end

  test "frontend uses Hotwire only" do
    assert_no_match BANNED_PINS, Rails.root.join("config/importmap.rb").read, "Use Turbo and Stimulus"
  end

  test "jobs only delegate to a model" do
    fat = ApplicationJob.descendants.reject { |job| FAT_JOB_DEBT.include?(job.name) }.select do |job|
      statements_in(job.instance_method(:perform)) > 1
    end

    assert_empty fat.map(&:name), "Move the work into a model method exposed as xxx_later / xxx_now and call it from perform"
  end

  test "model concerns stay small" do
    large = Dir[Rails.root.join("app/models/{concerns,*}/*.rb")].select { |path| File.foreach(path).count > MAX_CONCERN_LINES }

    assert_empty large.map { |path| relative(path) }, "Split concerns over #{MAX_CONCERN_LINES} lines by responsibility"
  end

  test "state-changing methods are verbs, not setters" do
    setters = model_modules.flat_map do |mod|
      mod.public_instance_methods(false).grep(/\Aset_|\Aupdate_\w+_status\z/).map { |name| "#{mod.name}##{name}" }
    end

    assert_empty setters, "Name state changes with a domain verb (feed.subscribe), not set_xxx / update_xxx_status"
  end

  test "scopes are named in domain terms" do
    sql_named = scope_names.grep(/\A(order|sort)(ed)?_by_|_by_(created|updated)_at\z/)

    assert_empty sql_named, "Name scopes with domain terms (chronologically, latest, unread)"
  end

  test "concerns are named for capabilities" do
    helpers = model_modules.map(&:name).grep(/Helpers?\z/)

    assert_empty helpers, "Name concerns with an adjective for the capability (Fetchable, Subscribable)"
  end

  private
    def connection
      ApplicationRecord.connection
    end

    def app_routes
      Rails.application.routes.routes.filter_map do |route|
        controller, action = route.defaults.values_at(:controller, :action)
        [ controller, action ] if controller && Rails.root.join("app/controllers/#{controller}_controller.rb").exist?
      end.uniq
    end

    def app_controllers
      Dir[Rails.root.join("app/controllers/**/*_controller.rb")].map do |path|
        relative(path).delete_prefix("app/controllers/").delete_suffix(".rb").camelize.constantize
      end
    end

    def model_modules
      Dir[Rails.root.join("app/models/**/*.rb")].map do |path|
        relative(path).delete_prefix("app/models/").delete_prefix("concerns/").delete_suffix(".rb").camelize.constantize
      end
    end

    def scope_names
      Dir[Rails.root.join("app/models/**/*.rb")].flat_map do |path|
        File.read(path).scan(/^\s*scope\s+:(\w+)/).flatten
      end
    end

    def statements_in(method)
      file, line = method.source_location
      definition = Prism.parse_file(file).value.breadth_first_search { |node| node.is_a?(Prism::DefNode) && node.location.start_line == line }
      definition.body&.body&.size.to_i
    end

    def relative(path)
      Pathname(path).relative_path_from(Rails.root).to_s
    end
end
