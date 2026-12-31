require "test_helper"

class ExhibitionTest < ActionDispatch::IntegrationTest
  test "exhibitions only contain visible works and orders require opt-in with contact" do
    work, draft = Painting.visible.first(2)
    work.update!(exhibition: "Вечер")
    draft.update!(exhibition: "Вечер", published: false)
    GallerySetting.current.update!(commissions: true)
    get root_path(exhibition: "Вечер")
    assert_select "a[data-genre]", count: 1
    assert_select ".exhibitions a[aria-current]", "Вечер"
    assert_select "#order", count: 0
    GallerySetting.current.update!(telegram: "artist")
    get root_path
    assert_select "#order a[href='https://t.me/artist']"
    assert_select "#order option", count: 1
    get artwork_path(work)
    assert_select "a", "Выставка «Вечер»"
  end

  test "only published work counters change without affecting editor locks" do
    work = Painting.visible.first
    version = work.lock_version
    %w[view save].each do |event|
      post interest_path(work), params: { event: event }
      assert_response :no_content
    end
    assert_equal [1, 1, version], work.reload.values_at(:views_count, :saves_count, :lock_version)
    post interest_path(work), params: { event: "other" }
    assert_response :bad_request
    work.update!(published: false)
    post interest_path(work), params: { event: "view" }
    assert_equal 1, work.reload.views_count
  end

  test "exhibitions stay ordered and unknown names fall back to the full gallery" do
    first, second, third = Painting.visible.first(3)
    first.update!(exhibition: "Зима")
    second.update!(exhibition: "Лето")
    third.update!(exhibition: "Зима")
    get root_path(exhibition: "Зима")
    assert_equal ["Вся галерея", "Зима", "Лето"], css_select(".exhibitions a").map(&:text)
    assert_select "a[data-genre]", count: 2
    get root_path(exhibition: "Другая")
    assert_select "a[data-genre]", count: Painting.visible.count
    assert_select ".exhibitions [aria-current]", "Вся галерея"
  end
end
