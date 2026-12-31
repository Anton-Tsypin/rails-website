require "test_helper"

class AdminTest < ActionDispatch::IntegrationTest
  setup do
    @old = ENV.to_h.slice("GALLERY_ADMIN_EMAIL", "GALLERY_ADMIN_DIGEST")
    ENV["GALLERY_ADMIN_EMAIL"] = "editor@example.org"
    ENV["GALLERY_ADMIN_DIGEST"] = BCrypt::Password.create("test-only", cost: 4)
  end

  teardown do
    %w[GALLERY_ADMIN_EMAIL GALLERY_ADMIN_DIGEST].each { |key| ENV[key] = @old[key] }
  end

  def sign_in
    post admin_login_path, params: { email: "editor@example.org", password: "test-only" }
    assert_redirected_to admin_path
  end

  test "private routes reject anonymous access and invalid passwords" do
    get admin_path
    assert_redirected_to admin_login_path
    get admin_export_path
    assert_redirected_to admin_login_path
    post admin_path, params: { design: { title: "Изменение" } }
    assert_redirected_to admin_login_path
    post admin_login_path, params: { email: "editor@example.org", password: "wrong" }
    assert_response :unauthorized
    assert_empty GallerySetting.all
  end

  test "preview is private, publication persists and logout invalidates session" do
    sign_in
    get admin_path
    assert_response :success
    assert_select "form#editor"
    Painting.visible.first.update!(exhibition: "Город")
    design = { title: "Этюды", details: "{{жанр}} · {{стиль}}", flock: "0", filters: "0" }
    post admin_path, params: { design: design, preview: "1" }
    assert_select "h1", "Этюды"
    assert_select ".exhibitions a", "Город"
    assert_includes response.headers["Cache-Control"], "no-store"
    assert_empty GallerySetting.all
    post admin_path, params: { design: design }
    assert_redirected_to admin_path
    get root_path
    assert_select "h1", "Этюды"
    assert_select "a > .caption small", "Пейзажи · Импрессионизм"
    assert_select "#meadow, [data-filter]", count: 0
    get admin_export_path
    assert_equal "Этюды", JSON.parse(response.body)["title"]
    delete admin_logout_path
    assert_empty AdminSession.all
    get admin_path
    assert_redirected_to admin_login_path
  end

  test "accent validates color, supports preview and exports the published value" do
    sign_in
    get admin_path
    assert_select "input#design_accent[type=color]"
    post admin_path, params: { design: { accent: "red" } }
    assert_response :unprocessable_content
    post admin_path, params: { design: { accent: "#ffefaf" }, preview: "1" }
    assert_includes response.body, "--on-accent: #000;"
    assert_empty GallerySetting.all
    post admin_path, params: { design: { accent: "#123456" } }
    get admin_export_path
    assert_equal "#123456", JSON.parse(response.body)["accent"]
    get root_path
    assert_includes response.body, "--on-accent: #fff;"
  end

  test "templates only replace known fields and escape markup" do
    sign_in
    post admin_path, params: { design: { heading: "{{неизвестно}}", ink: "red;}" } }
    assert_response :unprocessable_content
    post admin_path, params: { design: { heading: "<script>{{название}}</script>" } }
    get root_path
    assert_select ".caption script", count: 0
    assert_includes response.body, "&lt;script&gt;Маки&lt;/script&gt;"
  end

  test "painting management and originals require a session" do
    work = Painting.first
    get original_painting_path(work)
    assert_redirected_to admin_login_path
    post paintings_path
    assert_redirected_to admin_login_path
    patch painting_path(work)
    assert_redirected_to admin_login_path
    delete painting_path(work)
    assert_redirected_to admin_login_path
    assert Painting.exists?(work.id)
  end

  test "draft, publish, replace, download and delete" do
    sign_in
    get paintings_path
    assert_response :success
    get new_painting_path
    assert_response :success
    file = Rails.root.join("app/assets/images/demo-0.webp")
    data = { name: "Проба", genre: "Море", paint: "Масло", size: "20x30", style: "Этюд" }
    post paintings_path, params: { painting: data.merge(image: file_fixture_upload(file, "image/webp")) }
    assert_redirected_to paintings_path
    work = Painting.last
    assert_not work.published?
    get art_path(work, "preview")
    assert_response :not_found
    get artwork_path(work)
    assert_response :not_found
    get original_painting_path(work)
    assert_equal file.binread, response.body.b
    assert_includes response.headers["Cache-Control"], "no-store"
    get thumbnail_painting_path(work)
    assert_response :success
    assert_equal work.painting_image.thumbnail, response.body.b
    assert_includes response.headers["Cache-Control"], "no-store"
    get edit_painting_path(work)
    assert_response :success
    patch painting_path(work), params: { painting: { name: "Проба 2", published: "1", year: 2025, story: "Про море", availability: "available" } }
    assert_redirected_to paintings_path
    get root_path
    assert_select "strong", "Проба 2"
    assert_includes response.body, "Цена по запросу"
    get art_path(work, "preview")
    assert_equal "image/webp", response.media_type
    assert_not_equal file.binread, response.body.b
    etag = response.headers.fetch("ETag")
    get art_path(work, "preview"), headers: { "If-None-Match" => etag }
    assert_response :not_modified
    get art_path(work, "thumbnail"), headers: { "If-None-Match" => etag }
    assert_response :success
    assert_equal work.painting_image.thumbnail, response.body.b
    post admin_path, params: { design: { telegram: "../bad", contact_email: "bad" } }
    assert_response :unprocessable_content
    post admin_path, params: { design: { artist_name: "Тест", bio: "Автор", telegram: "@artist", contact_email: "paint@example.org" } }
    assert_redirected_to admin_path
    get root_path
    assert_select "#artist h2", "Тест"
    get artwork_path(work)
    assert_response :success
    assert_select "article p", "Про море"
    assert_includes response.body, "2025"
    assert_select ".contact a[href^='mailto:paint@example.org']"
    assert_select ".contact a[href^='https://t.me/artist?text=']"
    assert_includes response.body, ERB::Util.url_encode(artwork_url(work))
    patch painting_path(work), params: { painting: { availability: "sold", price: 789 } }
    get artwork_path(work)
    assert_select "h2", "Продано"
    assert_select ".contact strong", "Обсудить заказ"
    assert_no_match(/789 ₽/, response.body)
    original = work.storage_key
    patch painting_path(work), params: { painting: { image: file_fixture_upload(Rails.root.join("Gemfile"), "image/png") } }
    assert_response 422
    assert_equal original, work.reload.storage_key
    other = Rails.root.join("public/icon.png")
    patch painting_path(work), params: { painting: { image: file_fixture_upload(other, "image/png") } }
    assert_redirected_to paintings_path
    assert_not_equal original, work.reload.storage_key
    get art_path(work, "preview"), headers: { "If-None-Match" => etag }
    assert_response :success
    assert_equal PaintingImage.find_by!(painting: work).preview, response.body.b
    get original_painting_path(work)
    assert_equal other.binread, response.body.b
    get confirm_painting_path(work)
    assert_response :success
    delete painting_path(work), params: { lock_version: work.lock_version }
    assert_redirected_to paintings_path
    assert_not Painting.exists?(work.id)
    assert_not PaintingImage.exists?(painting_id: work.id)
    assert_not Rails.root.join("storage/test/originals", work.storage_key).exist?
  end

  test "stale edits are rejected before processing a replacement" do
    sign_in
    work = Painting.visible.first
    version = work.lock_version
    work.update!(name: "Сохранённое название")
    file = file_fixture_upload(Rails.root.join("Gemfile"), "image/png")
    patch painting_path(work), params: { painting: { name: "Старая версия", lock_version: version, image: file } }
    assert_redirected_to paintings_path
    assert_equal "Сохранённое название", work.reload.name
    assert work.demo?
  end

  test "validation points to the problem and keeps the entered data" do
    sign_in
    post admin_path, params: { design: { telegram: "not a handle" } }
    assert_response :unprocessable_content
    assert_select "[role=alert]", /Telegram/
    post paintings_path, params: { painting: { name: "Пейзаж", size: "0 × 20",
      image: file_fixture_upload(Rails.root.join("public/icon.png"), "image/png") } }
    assert_response :unprocessable_content
    assert_select "[role=alert]", /ширину и высоту/
    assert_select "[role=alert]", /выберите изображение заново/
    assert_select "input[name='painting[name]'][value='Пейзаж']"
  end
end
