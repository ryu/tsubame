require "test_helper"

class AdrInvariantsTest < ActiveSupport::TestCase
  ADR_DIR = Rails.root.join("docs/adr")
  HEARTBEAT_EXEMPT = {
    "clear_solid_queue_finished_jobs" => "Solid Queue housekeeping, not application work",
    "health_report" => "it is the job that reports missing heartbeats"
  }.freeze
  HEARTBEAT_DEBT = %w[ fetch_feeds ].freeze
  RAW_ENTRY_URL = /\b@?entry\.(content_)?url\b/

  test "every recurring task records a heartbeat that the health report watches" do
    unwatched = recurring_tasks.except(*HEARTBEAT_EXEMPT.keys, *HEARTBEAT_DEBT).keys.reject { |key| watched?(key) }

    assert_empty unwatched, "Call Heartbeat.beat(name) when the task succeeds and add name to Heartbeat::EXPECTED_INTERVALS (docs/adr/0020-production-failure-detection.md)"
  end

  test "heartbeat debt shrinks once a task is watched" do
    fixed = HEARTBEAT_DEBT.select { |key| watched?(key) }

    assert_empty fixed, "Remove these from HEARTBEAT_DEBT"
  end

  test "views link to entries only through safe_url_for_link" do
    raw = Dir[Rails.root.join("app/views/**/*.erb")].select { |path| File.read(path).match?(RAW_ENTRY_URL) }

    assert_empty raw.map { |path| Pathname(path).relative_path_from(Rails.root).to_s },
      "Feeds are third-party input: use entry.safe_url_for_link, which passes only http(s) (docs/adr/0012-entry-url-sanitize.md)"
  end

  test "ADRs are numbered without gaps and listed in the index with their titles" do
    index = ADR_DIR.join("README.md").read.scan(/^\| \[(\d{4})\]\((\S+)\) \| (.+?) \|$/)
    files = adr_files.map { |path| [ path.basename.to_s[/\A\d{4}/], path.basename.to_s, adr_title(path) ] }

    assert_equal (1..files.size).map { |n| format("%04d", n) }, files.map(&:first), "Number ADRs 0001, 0002, ... without gaps"
    assert_equal files, index, "List every ADR in docs/adr/README.md as | [NNNN](file) | title |, with the title from its heading"
  end

  test "ADRs record their status and date" do
    missing = adr_files.reject { |path| path.read.match?(/^- 状態: .+\n- 記録日: \d{4}-\d{2}-\d{2}/) }

    assert_empty missing.map { |path| path.basename.to_s }, "Start each ADR with '- 状態: ...' and '- 記録日: YYYY-MM-DD' under the heading"
  end

  private
    def recurring_tasks
      YAML.load_file(Rails.root.join("config/recurring.yml")).fetch("production")
    end

    def watched?(key)
      job = recurring_tasks.dig(key, "class")
      return false unless job

      Heartbeat.delete_all
      job.constantize.perform_now
      Heartbeat.where(name: Heartbeat::EXPECTED_INTERVALS.keys).exists?
    end

    def adr_files
      ADR_DIR.glob("[0-9][0-9][0-9][0-9]-*.md").sort
    end

    def adr_title(path)
      path.read[/\A# \d{4}\. (.+)$/, 1]
    end
end
