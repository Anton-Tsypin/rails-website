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
    design = { title: "Этюды", details: "{{жанр}} · {{стиль}}", flock: "0", filters: "0" }
    post admin_path, params: { design: design, preview: "1" }
    assert_select "h1", "Этюды"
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
    get original_painting_path(work)
    assert_equal file.binread, response.body.b
    get edit_painting_path(work)
    assert_response :success
    patch painting_path(work), params: { painting: { name: "Проба 2", published: "1" } }
    assert_redirected_to paintings_path
    get root_path
    assert_select "strong", "Проба 2"
    assert_includes response.body, "Цена по запросу"
    get art_path(work, "preview")
    assert_equal "image/webp", response.media_type
    assert_not_equal file.binread, response.body.b
    original = work.storage_key
    patch painting_path(work), params: { painting: { image: file_fixture_upload(Rails.root.join("Gemfile"), "image/png") } }
    assert_response 422
    assert_equal original, work.reload.storage_key
    other = Rails.root.join("public/icon.png")
    patch painting_path(work), params: { painting: { image: file_fixture_upload(other, "image/png") } }
    assert_redirected_to paintings_path
    assert_not_equal original, work.reload.storage_key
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
end
