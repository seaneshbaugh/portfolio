# frozen_string_literal: true

class PagePresenter < ApplicationPresenter
  include FrontEnd
  include Linkable
  include MetaContentable

  def initialize(page, template)
    super

    @page = page
  end

  def color_text
    return if @page.color.blank?

    tag.span(class: "inline-flex items-center gap-2") do
      @template.safe_join([
        tag.span("", class: "inline-block size-5 rounded border border-slate-300", style: "background-color: #{@page.color}", aria: { hidden: true }),
        tag.span(@page.color)
      ])
    end
  end

  def header_style
    "color: #{@page.color}" if @page.color.present?
  end

  def show_in_menu
    if @page.show_in_menu
      t("yes")
    else
      t("no")
    end
  end

  def visible
    if @page.visible
      t("yes")
    else
      t("no")
    end
  end

  private

  def link_text_method
    :title
  end

  def link_url_method
    :page_path
  end

  def page_path
    @template.page_path(@page)
  end
end
