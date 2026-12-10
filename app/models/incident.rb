class Incident < ApplicationRecord
  RETENTION = 30.days

  scope :since, ->(time) { where(created_at: time..) }
  scope :expired, -> { where(created_at: ...RETENTION.ago) }

  def self.summary
    group(:source, :error_class).order(count_all: :desc).count.map do |(source, error_class), count|
      "#{error_class} (#{source.presence || "unknown"}) × #{count}"
    end
  end
end
