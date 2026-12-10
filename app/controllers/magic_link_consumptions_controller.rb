class MagicLinkConsumptionsController < ApplicationController
  allow_unauthenticated_access only: :create

  def create
    if (user = MagicLink.consume(params[:magic_link_token]))
      start_new_session_for user
      redirect_to after_authentication_url
    else
      redirect_to new_session_path, alert: "リンクが無効または期限切れです。再度メールを送信してください。"
    end
  end
end
