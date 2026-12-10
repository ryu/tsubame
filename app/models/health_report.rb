class HealthReport
  FEED_ERROR_RATIO_THRESHOLD = 0.5

  def self.deliver
    new(since: Heartbeat.last_beat_at(:health_report) || 1.day.ago).deliver
  end

  attr_reader :since

  def initialize(since:)
    @since = since
  end

  def deliver
    OpsMailer.with(report: self).health_report.deliver_now if problems.any? && recipients.any?
    Heartbeat.beat(:health_report)
    Incident.expired.destroy_all
  end

  def problems
    @problems ||= incident_problems + heartbeat_problems + feed_problems
  end

  def recipients
    User.joins(:admin).pluck(:email_address)
  end

  private
    def incident_problems
      Incident.since(since).summary.map { |line| "未処理の例外: #{line}" }
    end

    def heartbeat_problems
      Heartbeat.overdue.map { |line| "定期処理が止まっています: #{line}" }
    end

    def feed_problems
      subscribed = Feed.where.associated(:subscriptions).distinct
      total = subscribed.count
      failing = subscribed.error.count
      return [] if total.zero? || failing.fdiv(total) < FEED_ERROR_RATIO_THRESHOLD

      [ "購読中のフィードの #{failing}/#{total} 件がエラーです。ネットワークか名前解決の障害を疑ってください" ]
    end
end
