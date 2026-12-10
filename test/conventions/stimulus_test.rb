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

  private
    def controllers
      Dir[Rails.root.join("app/javascript/controllers/*_controller.js")]
    end

    def keyboard_source
      Rails.root.join("app/javascript/controllers/keyboard_controller.js").read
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
