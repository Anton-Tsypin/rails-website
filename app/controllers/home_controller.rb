class HomeController < ApplicationController
  def index
    @works = Painting.visible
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
