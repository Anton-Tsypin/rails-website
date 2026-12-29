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
    assert_select "dialog", count: 1
    assert_select "#meadow[aria-hidden=true] img[alt]"
    assert_select "script[defer][src*='meadow']"
    assert_select "button#motion[aria-label]"
  end
end
