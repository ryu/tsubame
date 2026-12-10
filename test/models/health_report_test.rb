require "test_helper"

class HealthReportTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper

  setup { Heartbeat::EXPECTED_INTERVALS.each_key { |name| Heartbeat.beat(name) } }

  test "stays quiet when everything is healthy" do
    assert_no_emails { HealthReport.deliver }
    assert Heartbeat.last_beat_at(:health_report)
  end

  test "emails admins about incidents since the last report" do
    Heartbeat.beat(:health_report)
    travel 1.minute
    Incident.create!(error_class: "ActiveRecord::InvalidForeignKey", source: "application.active_job")

    assert_emails 1 do
      HealthReport.deliver
    end

    mail = ActionMailer::Base.deliveries.last
    assert_equal HealthReport.new(since: 1.day.ago).recipients, mail.to
    assert_match "ActiveRecord::InvalidForeignKey (application.active_job) × 1", mail.body.to_s
  end

  test "does not repeat incidents already reported" do
    Incident.create!(error_class: "ArgumentError", source: "application.active_job")
    HealthReport.deliver

    travel 1.minute
    assert_no_emails { HealthReport.deliver }
  end

  test "reports periodic tasks that stopped" do
    travel 2.days

    report = HealthReport.new(since: 1.day.ago)

    assert_includes report.problems.join, "entries.purge_expired"
    assert_includes report.problems.join, "backup"
  end

  test "reports when most subscribed feeds are failing" do
    Feed.where.associated(:subscriptions).find_each { |feed| feed.update!(status: :error) }

    assert_match(/購読中のフィード/, HealthReport.new(since: 1.day.ago).problems.join)
  end

  test "prunes incidents past retention" do
    old = Incident.create!(error_class: "ArgumentError", created_at: 31.days.ago)

    HealthReport.deliver

    assert_not Incident.exists?(old.id)
  end
end
