class AddArtistAndWorkDetails < ActiveRecord::Migration[8.1]
  def change
    add_column :gallery_settings, :artist_name, :string, default: "", null: false
    add_column :gallery_settings, :bio, :text, default: "", null: false
    add_column :gallery_settings, :contact_email, :string, default: "", null: false
    add_column :gallery_settings, :telegram, :string, default: "", null: false
    add_column :paintings, :story, :text, default: "", null: false
    add_column :paintings, :year, :integer
    add_column :paintings, :availability, :string, default: "inquire", null: false
  end
end
