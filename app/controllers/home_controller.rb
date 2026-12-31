class HomeController < ApplicationController
  include GalleryListing

  rate_limit to: 80, within: 1.minute, only: :interest, store: ActiveSupport::Cache::MemoryStore.new

  def interest
    increment = { "view" => "views_count = views_count + 1", "save" => "saves_count = saves_count + 1" }[params[:event]]
    return head :bad_request unless increment
    # SQL arithmetic keeps analytics independent of optimistic editing locks.
    Painting.where(id: params[:id], published: true).update_all(increment)
    head :no_content
  end

  def index
    load_gallery(params[:exhibition])
    @design = GallerySetting.current
  end

  def show
    @work = Painting.visible.find(params[:id])
    @design = GallerySetting.current
    @related = Painting.visible.where.not(id: @work.id).where(genre: @work.genre).limit(3)
  end

  def image
    work = Painting.visible.select(:id, :demo_id, :updated_at).find(params[:id])
    return head :not_found if work.demo?

    # Revalidate visibility on each request. Flash messages and page templates
    # must not change the validator for the same WebP file.
    expires_in 0, public: true, must_revalidate: true
    response.weak_etag = [work, params[:variant]]
    return head :not_modified if request.fresh?(response)

    field = params[:variant] == "thumbnail" ? :thumbnail : :preview
    data = PaintingImage.where(painting_id: work.id).pick(field)
    return head :not_found unless data

    send_data data, type: "image/webp", disposition: "inline"
  end
end
