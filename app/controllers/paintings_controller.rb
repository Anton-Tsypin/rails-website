class PaintingsController < StudioController
  before_action :load_painting, except: %i[index new create]
  rescue_from ActiveRecord::StaleObjectError do
    redirect_to paintings_path, alert: "Картина уже изменена. Откройте её заново."
  end
  rescue_from OriginalStore::Unavailable do
    render plain: "Хранилище недоступно. Повторите попытку позже.", status: :service_unavailable
  end

  def index
    @paintings = Painting.recent.load
  end

  def new
    @painting = Painting.new
    render :edit
  end

  def edit
  end

  def create
    @painting = Painting.new
    update
  end

  def update
    values = params.expect(painting: %i[name genre size paint style description price year exhibition story availability published image lock_version])
    image = values.delete(:image)
    if @painting.persisted? && values.key?(:lock_version) && values[:lock_version].to_s != @painting.lock_version.to_s
      raise ActiveRecord::StaleObjectError.new(@painting, "update")
    end
    @painting.assign_attributes(values)
    @painting.valid?
    @painting.errors.add(:image, "Выберите файл изображения.") if @painting.new_record? && !image
    if @painting.errors.any?
      @reselect_image = image.present?
      return render :edit, status: 422
    end

    old_key = @painting.storage_key
    if image
      copies = PaintingUpload.new(image).process
      key = SecureRandom.hex(16)
      OriginalStore.call(:put, key, image)
      @painting.assign_attributes(storage_key: key, filename: File.basename(image.original_filename), demo_id: nil)
    end

    begin
      Painting.transaction do
        @painting.save!
        if image
          record = PaintingImage.select(:id, :painting_id).find_or_initialize_by(painting: @painting)
          record.update!(copies)
        end
      end
    rescue ActiveRecord::ActiveRecordError
      remove_original(key)
      raise
    end
    remove_original(old_key) if image
    redirect_to paintings_path, notice: "Картина сохранена.", status: :see_other
  rescue PaintingUpload::Unavailable, OriginalStore::Unavailable
    @painting.errors.add(:image, "Не удалось сохранить файл. Выберите его снова и повторите попытку позже.")
    render :edit, status: :service_unavailable
  rescue PaintingUpload::Invalid
    @painting.errors.add(:image, "Нужен JPEG, PNG или WebP до 15 МБ и 40 мегапикселей.")
    render :edit, status: 422
  end

  def original
    if @painting.demo?
      send_file Rails.root.join("app/assets/images", @painting.demo_file), disposition: "attachment"
    else
      send_data OriginalStore.call(:get, @painting.storage_key), filename: @painting.filename,
        type: "application/octet-stream", disposition: "attachment"
    end
  end

  def thumbnail
    return head :not_found if @painting.demo?
    data = PaintingImage.where(painting_id: @painting.id).pick(:thumbnail)
    return head :not_found unless data

    send_data data, type: "image/webp", disposition: "inline"
  end

  def confirm
  end

  def destroy
    @painting.lock_version = params.require(:lock_version)
    @painting.destroy!
    remove_original(@painting.storage_key)
    redirect_to paintings_path, notice: "Картина удалена.", status: :see_other
  end

  private

  def load_painting
    @painting = Painting.find(params[:id])
  end

  def remove_original(key)
    OriginalStore.call(:delete, key) if key
  rescue OriginalStore::Unavailable
    Rails.logger.error("Pending original cleanup: #{key}")
    flash[:alert] = "Не удалось удалить прежний файл из закрытого хранилища."
  end
end
