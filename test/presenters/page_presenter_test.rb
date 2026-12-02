# frozen_string_literal: true

require "test_helper"

class PagePresenterTest < ActiveSupport::TestCase
  test "color labels remain readable without resolving the swatch color" do
    [ "#ffffff", "rebeccapurple", "currentColor", "var(--page-color)", "inherit" ].each do |color|
      presenter = PagePresenter.new(Page.new(color: color), view_context)
      fragment = Nokogiri::HTML.fragment(presenter.color_text)

      assert_equal color, fragment.text
      assert_equal "background-color: #{color}", fragment.at_css('[aria-hidden="true"]')["style"]
      assert_not_includes fragment.to_html, "contrast"
    end
  end

  test "#header_style returns the color style for page headers" do
    page = Page.new

    page.color = "#ffffff"

    page_presenter = PagePresenter.new(page, view_context)

    assert_equal("color: #ffffff", page_presenter.header_style)
  end

  private

  def view_context
    view_context = ActionView::Base.new(ActionView::LookupContext.new(ActionController::Base.view_paths), {}, ActionController::Base.new)

    view_context.extend(PagesHelper)

    view_context
  end
end
