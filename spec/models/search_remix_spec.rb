# frozen_string_literal: true
require 'rails_helper'
require 'support/shared_context'

RSpec.describe SearchRemix, type: :model do
  include_context 'user owns a hub with a feed and items'

  describe '.search_results_for' do
    it 'returns the ids for a given search string and hub' do
      feed_item = @feed_items.first
      search = double('Sunspot::Search', results: [feed_item], execute!: true)
      allow(FeedItem).to receive(:search).and_return(search)

      search_remix = described_class.create!(search_string: '#parenting', hub: @hub)

      expect(described_class.search_results_for(search_remix.id)).to eq([feed_item.id])
      expect(search).to have_received(:execute!)
    end

    it 'returns nothing for a search remix that no longer exists' do
      expect(described_class.search_results_for(0)).to eq([])
    end
  end

  it 'is named after its search string' do
    search_remix = described_class.new(search_string: 'Open Access')

    expect(search_remix.to_s).to eq("Search for 'Open Access'")
    expect(search_remix.url_key).to eq('search_for_open_access')
    expect(search_remix.default_remix_title).to eq('Remix of search: Open Access')
  end
end
