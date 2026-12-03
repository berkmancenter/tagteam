# frozen_string_literal: true

require 'rails_helper'

RSpec.describe HubFeed, '#fetch_latest_feed_item' do
  let(:hub) { create(:hub, :with_feed) }
  let(:hub_feed) { hub.hub_feeds.first }

  it 'returns the most recently published item of the feed' do
    items = hub_feed.feed.feed_items.to_a
    items.first.update_columns(date_published: 1.day.from_now)
    items.second.update_columns(date_published: nil)

    expect(hub_feed.fetch_latest_feed_item).to eq(items.first)
  end

  it 'returns nothing for a feed without items' do
    hub_feed.feed.feed_items.delete_all

    expect(hub_feed.fetch_latest_feed_item).to be_nil
  end
end
