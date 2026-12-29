require "test_helper"

class HomeTest < ActionDispatch::IntegrationTest
  test "home page loads" do
    get root_path
    assert_response :success
    assert_select "h1", "Зяблик"
    assert_select "a[data-genre] img[alt]", count: 6
    assert_select "dialog", count: 1
    assert_select "#meadow[aria-hidden=true] img[alt]"
    assert_select "script[defer][src*='meadow']"
    assert_select "button#motion[aria-label]"
  end
end
