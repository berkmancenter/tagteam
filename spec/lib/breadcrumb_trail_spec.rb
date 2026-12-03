# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BreadcrumbTrail do
  subject(:trail) { described_class.new }

  it 'starts empty' do
    expect(trail.items).to eq([])
  end

  it 'keeps the items in the order they were added' do
    trail.add('Home', '/')
    trail.add('Hubs', '/hubs')

    expect(trail.items.map(&:text)).to eq(%w[Home Hubs])
    expect(trail.items.map(&:url)).to eq(%w[/ /hubs])
  end

  it 'accepts an item without a link' do
    trail.add('Here')

    expect(trail.items.last.url).to be_nil
  end

  it 'turns the text into a string' do
    trail.add(2024, '/hubs/1/by_date/2024/00/00')

    expect(trail.items.last.text).to eq('2024')
  end

  it 'can be chained, also with <<' do
    trail.add('Home', '/').add('Hubs', '/hubs') << 'Here'

    expect(trail.items.map(&:text)).to eq(%w[Home Hubs Here])
  end
end
