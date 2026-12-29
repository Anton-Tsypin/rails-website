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
end
