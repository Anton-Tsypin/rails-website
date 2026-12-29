class CreateGallerySettings < ActiveRecord::Migration[8.1]
  def change
    create_table :gallery_settings do |t|
      t.string :title, default: "Галерея живописи"
      t.string :subtitle, default: ""
      t.string :paper, default: "#faf9f4"
      t.string :ink, default: "#1a211a"
      t.string :sky, default: "#e5e8df"
      t.string :font, default: "sans"
      t.integer :columns, default: 3
      t.integer :banner, default: 178
      t.boolean :flock, default: true
      t.boolean :filters, default: true
      t.string :heading, default: "{{название}}"
      t.string :price, default: "{{цена}}"
      t.text :details, default: "Холст, {{краски}} · {{размер}}\n{{стиль}}"
      t.text :viewer, default: "{{название}}\n{{цена}}\nХолст, {{краски}} · {{размер}}\n{{стиль}}"
      t.timestamps
    end
    create_table :admin_sessions do |t|
      t.datetime :expires_at, null: false
    end
  end
end
