# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BootstrapPaginationRenderer, type: :helper do
  def collection(page:, total: 95, per_page: 10)
    WillPaginate::Collection.create(page, per_page, total) { |pager| pager.replace([]) }
  end

  def pagination(page:, **options)
    html = helper.will_paginate(collection(page: page, **options.slice(:total, :per_page)),
                                { renderer: described_class, previous_label: 'Previous', next_label: 'Next' }
                                  .merge(options.except(:total, :per_page)))
    Capybara.string(html.to_s)
  end

  before do
    controller.request.path_parameters.merge!(controller: 'hubs', action: 'index')
  end

  it 'renders nothing when there is only one page' do
    expect(helper.will_paginate(collection(page: 1, total: 5), renderer: described_class)).to be_nil
  end

  it 'renders a Bootstrap pagination list' do
    page = pagination(page: 2)

    expect(page).to have_css('ul.pagination > li.page-item', count: 12)
    expect(page).to have_no_css('ul.pagination > :not(li)')
    expect(page.find('ul')[:class]).to eq('pagination')
  end

  it 'links every page with a page-link' do
    page = pagination(page: 2)

    expect(page).to have_css('li.page-item > a.page-link', text: '3')
    expect(page.find('a.page-link', text: '3')[:href]).to eq('/hubs?page=3')
  end

  it 'marks the current page, which is not a link' do
    page = pagination(page: 2)

    expect(page).to have_css('li.page-item.active[aria-current=page] > span.page-link', text: '2')
    expect(page).to have_no_link('2', exact: true)
  end

  it 'links the previous and the next page' do
    page = pagination(page: 2)

    expect(page.find('li.page-item.prev > a.page-link', text: 'Previous')[:href]).to eq('/hubs?page=1')
    expect(page.find('li.page-item.next > a.page-link', text: 'Next')[:href]).to eq('/hubs?page=3')
    expect(page.find('li.prev > a')[:rel]).to eq('prev')
    expect(page.find('li.next > a')[:rel]).to eq('next')
  end

  it 'disables "previous" on the first page' do
    page = pagination(page: 1)

    expect(page).to have_css('li.page-item.prev.disabled > span.page-link', text: 'Previous')
    expect(page).to have_css('li.page-item.next > a.page-link')
  end

  it 'disables "next" on the last page' do
    page = pagination(page: 10)

    expect(page).to have_css('li.page-item.next.disabled > span.page-link', text: 'Next')
    expect(page).to have_css('li.page-item.prev > a.page-link')
  end

  it 'shows a gap where pages are left out' do
    page = pagination(page: 5, inner_window: 1, outer_window: 0)

    expect(page).to have_css('li.page-item.disabled > span.page-link', text: '…', count: 2)
    expect(page.all('li.page-item').map(&:text)).to eq(%w[Previous 1 … 4 5 6 … 10 Next])
  end

  it 'adds the class it is given to the list' do
    page = pagination(page: 2, class: 'pagination-sm')

    expect(page.find('ul')[:class]).to eq('pagination pagination-sm')
  end

  it 'uses the name it is given for the page parameter' do
    page = pagination(page: 2, param_name: 'taggers_page')

    expect(page.find('a.page-link', text: '3')[:href]).to eq('/hubs?taggers_page=3')
  end
end
