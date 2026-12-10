class Heartbeat < ApplicationRecord
  EXPECTED_INTERVALS = {
    "entries.purge_expired" => 26.hours,
    "backup" => 26.hours
  }.freeze

  validates :name, presence: true, uniqueness: true

  def self.beat(name)
    find_or_initialize_by(name: name.to_s).update!(beat_at: Time.current)
  end

  def self.last_beat_at(name)
    find_by(name: name.to_s)&.beat_at
  end

  def self.overdue
    EXPECTED_INTERVALS.filter_map do |name, interval|
      last = last_beat_at(name)
      last.nil? ? "#{name}: 一度も記録されていません" : ("#{name}: 最終 #{last.to_fs(:db)}" if last < interval.ago)
    end
  end
end
