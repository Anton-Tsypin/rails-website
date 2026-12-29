class HomeController < ApplicationController
  rate_limit to: 80, within: 1.minute, only: :interest, store: ActiveSupport::Cache::MemoryStore.new

  def interest
    increment = { "view" => "views_count = views_count + 1", "save" => "saves_count = saves_count + 1" }[params[:event]]
    return head :bad_request unless increment
    # SQL arithmetic keeps analytics independent of optimistic editing locks.
    Painting.where(id: params[:id], published: true).update_all(increment)
    head :no_content
  end

  def index
    @works = Painting.visible
    @exhibitions = @works.map(&:exhibition).reject(&:blank?).uniq
    if @exhibitions.include?(params[:exhibition])
      @exhibition = params[:exhibition]
      @works = @works.select { |item| item.exhibition == @exhibition }
    end
    @design = GallerySetting.current
  end

  def show
    @work = Painting.visible.find(params[:id])
    @design = GallerySetting.current
    @related = Painting.visible.where.not(id: @work.id).where(genre: @work.genre).limit(3)
  end

  def image
    work = Painting.visible.find(params[:id])
    return head :not_found if work.demo?
    return unless stale?(etag: [work, params[:variant]], public: true)

    field = params[:variant] == "thumbnail" ? :thumbnail : :preview
    send_data PaintingImage.where(painting: work).pick(field), type: "image/webp", disposition: "inline"
  end
end
