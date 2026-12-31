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
end
