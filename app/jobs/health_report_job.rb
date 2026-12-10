class HealthReportJob < ApplicationJob
  queue_as :default

  def perform
    HealthReport.deliver
  end
end
