class AdminController < ApplicationController
  before_action :no_store
  before_action :require_admin, except: %i[login create]
  rate_limit to: 8, within: 5.minutes, only: :create,
    store: ActiveSupport::Cache::MemoryStore.new,
    with: -> { render plain: "Слишком много попыток. Повторите через 5 минут.", status: 429 }

  def login
  end

  def create
    if AdminSession.authenticate(params[:email].to_s, params[:password].to_s)
      reset_session
      AdminSession.where(expires_at: ..Time.current).delete_all
      session[:admin_id] = AdminSession.create!(id: SecureRandom.random_number(2**62), expires_at: 8.hours.from_now).id
      redirect_to admin_path, status: :see_other
    else
      flash.now[:alert] = "Проверьте адрес почты и пароль."
      render :login, status: :unauthorized
    end
  end

  def logout
    @admin.destroy!
    reset_session
    redirect_to admin_login_path, status: :see_other
  end

  def edit
    @design = GallerySetting.current
  end

  def export
    send_data GallerySetting.current.attributes.slice(*GallerySetting::FIELDS.map(&:to_s)).to_json,
      filename: "gallery-design.json", type: "application/json"
  end

  def update
    @design = GallerySetting.current
    @design.assign_attributes(params.expect(design: GallerySetting::FIELDS))
    unless @design.valid?
      return render plain: "Проверьте настройки. Шаблоны допускают только поля из списка и указанное число строк.", status: 422 if params[:preview]
      return render :edit, status: 422
    end
    if params[:preview]
      @works = HomeController::WORKS
      render "home/index"
    else
      @design.save!
      redirect_to admin_path, notice: "Изменения опубликованы.", status: :see_other
    end
  end

  private

  def require_admin
    @admin = AdminSession.find_by(id: session[:admin_id], expires_at: Time.current..)
    redirect_to admin_login_path unless @admin
  end
end
