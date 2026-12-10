require "test_helper"

class StimulusTest < ActiveSupport::TestCase
  MAX_LINES = 50
  LINE_DEBT = {
    "badge_controller.js" => 60,
    "entry_nav_controller.js" => 60,
    "keyboard_controller.js" => 90,
    "pin_controller.js" => 95,
    "feed_list_controller.js" => 95,
    "entry_list_controller.js" => 110,
    "hatena_bookmark_controller.js" => 150
  }.freeze
  CHILD_ACCESS = /this\.(has)?\w+Targets?\b|querySelector|\.children\b|getElementsBy/
  LIBRARY_EVENT_PREFIXES = %w[ turbo ].freeze
  HELP_LABELS = { " " => "Space", "SHIFT+ " => "Shift+Space", "A" => "Shift+A" }.freeze

  test "controllers have a single responsibility" do
    large = controllers.filter_map do |path|
      name, lines = File.basename(path), File.foreach(path).count
      "#{name}: #{lines} lines" if lines > LINE_DEBT.fetch(name, MAX_LINES)
    end

    assert_empty large, "Split the controller, or move shared logic to app/javascript/lib/"
  end

  test "connect does not touch child elements" do
    offenders = controllers.select { |path| connect_body(File.read(path))&.match?(CHILD_ACCESS) }

    assert_empty offenders.map { |path| File.basename(path) },
      "Children may not be parsed yet in connect(). Use data-action or xxxTargetConnected()"
  end

  test "help dialog lists exactly the keyboard shortcuts" do
    command_keys = keyboard_source[/static commandMap = \{(.*?)\}/m, 1].scan(/^\s*"([^"]+)":/).flatten
    help_keys = Rails.root.join("app/views/home/index.html.erb").read.scan(/<kbd>([^<]+)<\/kbd>/).flatten

    assert_equal command_keys.map { |key| HELP_LABELS.fetch(key, key) }.sort, help_keys.sort
  end

  test "every data-controller names an existing controller" do
    missing = view_identifiers.reject { |identifier| controller_source(identifier) }

    assert_empty missing, "No app/javascript/controllers/<name>_controller.js for these identifiers"
  end

  test "every data-action calls a public method of an existing controller" do
    broken = action_descriptors.filter_map do |descriptor|
      identifier, method = descriptor[/(?:->)?([\w-]+)#(\w+)\z/, 1], descriptor[/#(\w+)\z/, 1]
      source = controller_source(identifier)
      descriptor unless source && public_method?(source, method)
    end

    assert_empty broken, "The controller or method in these data-action descriptors does not exist"
  end

  test "every custom event a view listens to is dispatched by its controller" do
    silent = action_descriptors.filter_map do |descriptor|
      prefix, event = descriptor.match(/\A([\w-]+):([\w-]+)->/)&.captures
      next if prefix.nil? || LIBRARY_EVENT_PREFIXES.include?(prefix)

      descriptor unless dispatched_events(prefix).include?(event)
    end

    assert_empty silent, "Nothing dispatches these events, so the action never runs"
  end

  test "every keyboard command is either wired to an action or invoked through an outlet" do
    commands = keyboard_source[/static commandMap = \{(.*?)\}/m, 1].scan(/:\s*"([\w-]+)"/).flatten
    direct = user_activation_commands.keys
    wired = action_descriptors.filter_map { |descriptor| descriptor[/\Akeyboard:([\w-]+)->/, 1] }

    assert_empty commands - direct - wired, "These keys do nothing: wire them in a view or add them to userActivationCommands"
  end

  test "commands invoked through outlets reach a declared outlet and an existing method" do
    outlets = keyboard_source[/static outlets = \[(.*?)\]/m, 1].scan(/"([\w-]+)"/).flatten

    broken = user_activation_commands.filter_map do |command, (property, method)|
      outlet = property.delete_suffix("Outlet").underscore.dasherize
      source = controller_source(outlet)
      command unless outlets.include?(outlet) && source && public_method?(source, method)
    end

    assert_empty broken
  end

  test "every declared outlet and target is used by a view" do
    unused = controllers.flat_map do |path|
      identifier = File.basename(path, "_controller.js").dasherize
      source = File.read(path)
      outlets = source[/static outlets = \[(.*?)\]/m, 1].to_s.scan(/"([\w-]+)"/).flatten.map { |name| "data-#{identifier}-#{name}-outlet" }
      targets = source[/static targets = \[(.*?)\]/m, 1].to_s.scan(/"(\w+)"/).flatten.map { |name| %(data-#{identifier}-target="#{name}") }
      (outlets + targets).reject { |attribute| views_source.include?(attribute) }
    end

    assert_empty unused, "A missing outlet or target makes the controller silently do nothing"
  end

  test "every target a view declares is listed in its controller" do
    undeclared = views_source.scan(/data-([\w-]+)-target="(\w+)"/).uniq.reject do |identifier, name|
      controller_source(identifier).to_s[/static targets = \[(.*?)\]/m, 1].to_s.include?(%("#{name}"))
    end

    assert_empty undeclared.map { |pair| pair.join(".") }
  end

  private
    def controllers
      Dir[Rails.root.join("app/javascript/controllers/*_controller.js")]
    end

    def keyboard_source
      Rails.root.join("app/javascript/controllers/keyboard_controller.js").read
    end

    def views_source
      @views_source ||= Dir[Rails.root.join("app/views/**/*.erb")].map { |path| File.read(path) }.join("\n")
    end

    def view_identifiers
      attributes = views_source.scan(/data-controller="([^"]+)"/).flatten + views_source.scan(/controller: "([^"]+)"/).flatten
      attributes.flat_map(&:split).uniq
    end

    def action_descriptors
      attributes = views_source.scan(/data-action="([^"]+)"/m).flatten + views_source.scan(/action: "([^"]+)"/).flatten
      attributes.flat_map(&:split).uniq
    end

    def controller_source(identifier)
      path = Rails.root.join("app/javascript/controllers/#{identifier.underscore}_controller.js")
      path.read if path.exist?
    end

    def public_method?(source, method)
      source.match?(/^\s+(?:async\s+)?#{Regexp.escape(method)}\([^)]*\)\s*\{/)
    end

    def dispatched_events(identifier)
      source = controller_source(identifier).to_s
      return keyboard_source[/static commandMap = \{(.*?)\}/m, 1].scan(/:\s*"([\w-]+)"/).flatten if identifier == "keyboard"

      source.scan(/this\.dispatch\("([\w-]+)"/).flatten
    end

    def user_activation_commands
      keyboard_source[/static userActivationCommands = \{(.*?)\n  \}/m, 1].scan(/"([\w-]+)":\s*\["(\w+)",\s*"(\w+)"\]/).to_h { |command, property, method| [ command, [ property, method ] ] }
    end

    def connect_body(source)
      start = source =~ /^\s*connect\(\)\s*\{/
      return unless start

      opening = source.index("{", start)
      depth = 0
      source[opening..].each_char.with_index do |char, index|
        depth += 1 if char == "{"
        depth -= 1 if char == "}"
        return source[opening, index + 1] if depth.zero?
      end
    end
end
