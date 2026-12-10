require "test_helper"

class IncidentTest < ActiveSupport::TestCase
  test "unhandled errors reported the way Solid Queue reports failed jobs become incidents" do
    assert_difference "Incident.count", 1 do
      Rails.error.report(ArgumentError.new("boom"), handled: false, source: "application.active_job")
    end

    incident = Incident.last
    assert_equal "ArgumentError", incident.error_class
    assert_equal "boom", incident.message
  end

  test "handled warnings such as fetch failures are only logged" do
    assert_no_difference "Incident.count" do
      Rails.error.report(Net::OpenTimeout.new, handled: true, severity: :warning, source: "feed.fetch")
    end
  end

  test "process exits from runners and signals are not incidents" do
    assert_no_difference "Incident.count" do
      Rails.error.report(SystemExit.new(0), handled: false, source: "application.runner.railties")
      Rails.error.report(Interrupt.new, handled: false)
    end
  end

  test "summary groups incidents by source and class" do
    2.times { Incident.create!(error_class: "ArgumentError", source: "application.active_job") }
    Incident.create!(error_class: "FrozenError", source: nil)

    assert_equal [ "ArgumentError (application.active_job) × 2", "FrozenError (unknown) × 1" ], Incident.summary
  end
end
