require_relative "../demo_paintings"

class CreatePaintings < ActiveRecord::Migration[8.1]
  def up
    create_table :paintings do |t|
      t.string :name, :genre, :size, :paint, :style, null: false
      t.text :description, null: false
      t.integer :price, :demo_id
      t.boolean :published, default: false, null: false
      t.string :filename, :storage_key
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    create_table :painting_images do |t|
      t.references :painting, null: false, index: { unique: true }, foreign_key: { on_delete: :cascade }
      t.binary :preview, :thumbnail, null: false
    end
    table = Class.new(ActiveRecord::Base) { self.table_name = "paintings" }
    table.insert_all!(DemoPaintings.rows)
  end

  def down
    drop_table :painting_images
    drop_table :paintings
  end
end
