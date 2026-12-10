class OpsMailer < ApplicationMailer
  def health_report
    @report = params[:report]
    mail(to: @report.recipients, subject: "Tsubame: #{@report.problems.size} 件の問題があります")
  end
end
