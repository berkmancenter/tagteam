# frozen_string_literal: true

require 'will_paginate/view_helpers/action_view'

# Renders will_paginate links as a Bootstrap 5 pagination component:
#
#   will_paginate @items, renderer: BootstrapPaginationRenderer
class BootstrapPaginationRenderer < WillPaginate::ActionView::LinkRenderer
  ELLIPSIS = '&hellip;'

  def to_html
    items = pagination.map do |item|
      item.is_a?(Integer) ? page_number(item) : send(item)
    end

    tag(:ul, items.join(@options[:link_separator]), class: ['pagination', @options[:class]].compact.join(' '))
  end

  # The <ul> is the pagination component itself: the wrapping element only
  # labels it.
  def container_attributes
    { role: 'navigation', 'aria-label': @template.will_paginate_translate(:container_aria_label) { 'Pagination' } }
  end

  protected

  def page_number(page)
    if page == current_page
      page_item(tag(:span, page, class: 'page-link'), 'active', 'aria-current': 'page')
    else
      page_item(link(page, page, class: 'page-link', rel: rel_value(page)))
    end
  end

  def gap
    page_item(tag(:span, ELLIPSIS, class: 'page-link'), 'disabled')
  end

  def previous_page
    page = @collection.current_page > 1 && @collection.current_page - 1
    previous_or_next_page(page, @options[:previous_label], 'prev')
  end

  def next_page
    page = @collection.current_page < total_pages && @collection.current_page + 1
    previous_or_next_page(page, @options[:next_label], 'next')
  end

  def previous_or_next_page(page, text, classname, _aria_label = nil)
    if page
      page_item(link(text, page, class: 'page-link', rel: classname), classname)
    else
      page_item(tag(:span, text, class: 'page-link'), "#{classname} disabled")
    end
  end

  private

  def page_item(content, classname = nil, attributes = {})
    tag(:li, content, attributes.merge(class: ['page-item', classname].compact.join(' ')))
  end
end
