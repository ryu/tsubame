class AddIntegrityConstraintsToFeedsAndSubscriptions < ActiveRecord::Migration[8.1]
  FETCH_INTERVALS = [ 10, 30, 60, 180, 360, 720, 1440 ].freeze

  def up
    execute "UPDATE feeds SET next_fetch_at = CURRENT_TIMESTAMP WHERE next_fetch_at IS NULL"
    execute "UPDATE feeds SET status = 1 WHERE status NOT IN (0, 1)"
    execute "UPDATE feeds SET fetch_interval_minutes = 360 WHERE fetch_interval_minutes NOT IN (#{FETCH_INTERVALS.join(", ")})"
    execute "UPDATE subscriptions SET rate = MIN(MAX(rate, 0), 5)"

    change_column_null :feeds, :next_fetch_at, false
    add_check_constraint :feeds, "status IN (0, 1)", name: "feeds_status_known"
    add_check_constraint :feeds, "fetch_interval_minutes IN (#{FETCH_INTERVALS.join(", ")})", name: "feeds_fetch_interval_offered"
    add_check_constraint :subscriptions, "rate BETWEEN 0 AND 5", name: "subscriptions_rate_range"
  end

  def down
    remove_check_constraint :subscriptions, name: "subscriptions_rate_range"
    remove_check_constraint :feeds, name: "feeds_fetch_interval_offered"
    remove_check_constraint :feeds, name: "feeds_status_known"
    change_column_null :feeds, :next_fetch_at, true
  end
end
