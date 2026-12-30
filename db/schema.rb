# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_07_05_000000) do
  create_table "admin_sessions", force: :cascade do |t|
    t.datetime "expires_at", null: false
  end

  create_table "gallery_settings", force: :cascade do |t|
    t.string "title", default: "Галерея живописи"
    t.string "subtitle", default: ""
    t.string "paper", default: "#faf9f4"
    t.string "ink", default: "#1a211a"
    t.string "sky", default: "#e5e8df"
    t.string "font", default: "sans"
    t.integer "columns", default: 3
    t.integer "banner", default: 178
    t.boolean "flock", default: true
    t.boolean "filters", default: true
    t.string "heading", default: "{{название}}"
    t.string "price", default: "{{цена}}"
    t.text "details", default: "Холст, {{краски}} · {{размер}}\n{{стиль}}"
    t.text "viewer", default: "{{название}}\n{{цена}}\nХолст, {{краски}} · {{размер}}\n{{стиль}}"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "artist_name", default: "", null: false
    t.text "bio", default: "", null: false
    t.string "contact_email", default: "", null: false
    t.string "telegram", default: "", null: false
    t.boolean "commissions", default: false, null: false
    t.string "accent", default: "#2448b4", null: false
  end

  create_table "painting_images", force: :cascade do |t|
    t.integer "painting_id", null: false
    t.binary "preview", null: false
    t.binary "thumbnail", null: false
    t.index ["painting_id"], name: "index_painting_images_on_painting_id", unique: true
  end

  create_table "paintings", force: :cascade do |t|
    t.string "name", null: false
    t.string "genre", null: false
    t.string "size", null: false
    t.string "paint", null: false
    t.string "style", null: false
    t.text "description", null: false
    t.integer "price"
    t.integer "demo_id"
    t.boolean "published", default: false, null: false
    t.string "filename"
    t.string "storage_key"
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "story", default: "", null: false
    t.integer "year"
    t.string "availability", default: "inquire", null: false
    t.string "exhibition", default: "", null: false
    t.bigint "views_count", default: 0, null: false
    t.bigint "saves_count", default: 0, null: false
  end

  add_foreign_key "painting_images", "paintings", on_delete: :cascade
end
