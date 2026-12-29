class PaintingsController < StudioController
  before_action :load_painting, except: %i[index new create]
  rescue_from ActiveRecord::StaleObjectError do
    redirect_to paintings_path, alert: "Картина уже изменена. Откройте её заново."
  end
  rescue_from OriginalStore::Unavailable do
    render plain: "Хранилище недоступно. Повторите попытку позже.", status: :service_unavailable
  end

  def index
    @paintings = Painting.recent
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
    @painting.assign_attributes(values)
    @painting.valid?
    @painting.errors.add(:image, "Выберите файл изображения.") if @painting.new_record? && !image
    return render :edit, status: 422 if @painting.errors.any?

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
          record = PaintingImage.find_or_initialize_by(painting: @painting)
          record.update!(copies)
        end
      end
    rescue ActiveRecord::ActiveRecordError
      remove_original(key)
      raise
    end
    remove_original(old_key) if image
    redirect_to paintings_path, notice: "Картина сохранена.", status: :see_other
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
    send_data @painting.painting_image.thumbnail, type: "image/webp", disposition: "inline"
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
