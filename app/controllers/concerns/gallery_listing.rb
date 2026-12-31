module GalleryListing
  private

  def load_gallery(exhibition = nil)
    # Keep stories, storage metadata and counters out of the card query.
    @works = Painting.visible.select(:id, :name, :genre, :size, :paint, :style, :description,
      :price, :availability, :exhibition, :demo_id, :lock_version)

    # Reuse the loaded cards on the main page. For an exhibition only fetch
    # the names of the other exhibitions, preserving newest-first order.
    @exhibitions = if exhibition.present?
      Painting.visible.where.not(exhibition: "").group(:exhibition)
        .reorder(Arel.sql("MAX(id) DESC")).pluck(:exhibition)
    else
      @works.map(&:exhibition).reject(&:blank?).uniq
    end
    if @exhibitions.include?(exhibition)
      @exhibition = exhibition
      @works = @works.where(exhibition: exhibition)
    end
    @works.load
  end
end
