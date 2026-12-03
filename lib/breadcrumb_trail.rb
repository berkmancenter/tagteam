# frozen_string_literal: true

# The trail of links shown at the top of a page. Controllers add to it through
# the +breadcrumbs+ helper; the layout renders it with
# shared/_breadcrumbs.html.haml.
class BreadcrumbTrail
  Item = Struct.new(:text, :url)

  attr_reader :items

  def initialize
    @items = []
  end

  def add(text, url = nil)
    items << Item.new(text.to_s, url)
    self
  end
  alias << add
end
