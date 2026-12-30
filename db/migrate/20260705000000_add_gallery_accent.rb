class AddGalleryAccent < ActiveRecord::Migration[8.1]
  def change
    add_column :gallery_settings, :accent, :string, default: "#2448b4", null: false
  end
end
