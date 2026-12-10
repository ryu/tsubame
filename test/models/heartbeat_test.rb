require "test_helper"

class HeartbeatTest < ActiveSupport::TestCase
  test "beat records the latest time once per name" do
    freeze_time

    2.times { Heartbeat.beat(:backup) }

    assert_equal 1, Heartbeat.where(name: "backup").count
    assert_equal Time.current, Heartbeat.last_beat_at(:backup)
  end

  test "overdue lists expected heartbeats that are missing or too old" do
    Heartbeat.beat(:backup)
    travel_to 27.hours.ago do
      Heartbeat.beat("entries.purge_expired")
    end

    overdue = Heartbeat.overdue

    assert_equal 1, overdue.size
    assert_match(/\Aentries\.purge_expired: 最終/, overdue.first)
  end

  test "purging expired entries records a heartbeat" do
    assert_changes -> { Heartbeat.last_beat_at("entries.purge_expired") } do
      Entry.purge_expired
    end
  end
end
