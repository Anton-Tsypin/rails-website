class StudioController < ApplicationController
  before_action :no_store
  before_action :require_admin

  private

  def require_admin
    @admin = AdminSession.find_by(id: session[:admin_id], expires_at: Time.current..)
    redirect_to admin_login_path unless @admin
  end
end
