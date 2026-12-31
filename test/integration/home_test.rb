require "test_helper"

class HomeTest < ActionDispatch::IntegrationTest
  test "home page loads" do
    get root_path
    assert_response :success
    assert_select "h1", "Галерея живописи"
    assert_select "a[data-genre] img[alt]", count: 12
    assert_select "a .caption b", text: /₽/, count: 12
    assert_select "a > .caption small", count: 24
    assert_select "[data-filter]", count: 5
    assert_select ".view-switch [data-view]", count: 2
    assert_select ".filters button:first-child sup", "12"
    assert_select "button.expand[aria-haspopup=dialog]", count: 12
    assert_select ".demo-label", count: 12
    assert_select "[data-save]", count: 12
    assert_select "#artist", count: 0
    assert_select "dialog", count: 1
    assert_select "#meadow[aria-hidden=true] img[alt]"
    assert_select "script[defer][src*='meadow']"
    assert_select "button#motion[aria-label]"
  end

  test "demo pages cannot be mistaken for offers" do
    GallerySetting.current.update!(contact_email: "art@example.org")
    work = Painting.visible.first
    get artwork_path(work)
    assert_response :success
    assert_select "h1", work.name
    assert_select "#interior[data-size=?]", work.size
    assert_select "#interior [data-room]", count: 4
    assert_select "#interior .corners button[aria-label]", count: 4
    assert_select "#interior [data-angle]", count: 3
    assert_select "#calibrate input[type=number]", count: 2
    assert_select "script[defer][src*='wall_projection']"
    assert_select "#interior img[alt=?]", work.name
    assert_select "meta[property='og:image']"
    assert_includes response.body, "Демо"
    assert_select ".contact", count: 0
  end

  test "only the page's theme can use an inline style and room photos are allowed" do
    get root_path
    policy = response.headers.fetch("Content-Security-Policy")
    nonce = css_select("style[nonce]").first["nonce"]
    assert_not_empty nonce
    assert_includes policy, "style-src 'self' 'nonce-#{nonce}'"
    assert_includes policy, "script-src 'self'"
    assert_includes policy, "img-src 'self' blob:"
    assert_includes policy, "frame-ancestors 'self'"
    refute_includes policy, "unsafe-inline"
    get artwork_path(Painting.visible.first)
    refute_includes response.headers.fetch("Content-Security-Policy"), nonce
  end

  test "missing web copies return 404 on both public image routes" do
    work = Painting.visible.first
    work.update!(demo_id: nil)
    %w[preview thumbnail].each do |variant|
      get art_path(work, variant)
      assert_response :not_found
    end
  end

  test "cached image validators never bypass unpublishing" do
    work = Painting.visible.first
    work.update!(demo_id: nil)
    PaintingImage.create!(painting: work, preview: "preview", thumbnail: "thumb")
    get art_path(work, "preview")
    assert_response :success
    assert_includes response.headers["Cache-Control"], "must-revalidate"
    etag = response.headers.fetch("ETag")
    work.update!(published: false)
    get art_path(work, "preview"), headers: { "If-None-Match" => etag }
    assert_response :not_found
  end
end
