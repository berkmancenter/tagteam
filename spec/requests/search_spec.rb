# frozen_string_literal: true

require 'rails_helper'

# The queries TagTeam sends to Solr, against a real Solr with the schema in
# solr/conf. See spec/support/solr.rb for how to run these examples.
RSpec.describe 'Searching', :solr, type: :request do
  include_context 'a populated hub'

  let(:other_hub) { create(:hub, title: 'Zoology news') }
  let(:other_bookmark) do
    create(:feed_item, title: 'A bookmarked article about zebras', url: 'https://example.org/zebras')
  end

  before do
    owner.has_role!(:owner, other_hub)
    owner.get_default_bookmarking_bookmark_collection_for(other_hub.id).feed_items << other_bookmark
    bookmark.update!(date_published: Time.zone.local(2021, 3, 9, 12))

    index(FeedItem.all, Hub.all, User.all, Feed.all, HubFeed.all, FeedRetrieval.all)
  end

  describe 'for items in a hub' do
    it 'finds an item by a word of its title' do
      get item_search_hub_path(hub, q: 'bookmarked')

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(bookmark.title)
      expect(response.body).not_to include(other_bookmark.title)
      expect(response.body).not_to include(CGI.escapeHTML(feed_item.title))
    end

    it 'finds an item by a word of its description' do
      get item_search_hub_path(hub, q: 'bookmarklet')

      expect(response.body).to include(bookmark.title)
    end

    it 'finds the items that have a tag' do
      get item_search_hub_path(hub), params: { q: '#oa.new' }

      expect(response.body).to include(bookmark.title)
      expect(response.body).not_to include(CGI.escapeHTML(feed_item.title))
    end

    it 'finds every item of the hub for a tag a filter adds to all of them' do
      get item_search_hub_path(hub), params: { q: '#oa.tracked' }

      expect(response.body).to include(bookmark.title, CGI.escapeHTML(feed_item.title))
    end

    it 'says so when nothing matches' do
      get item_search_hub_path(hub, q: 'zebras')

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Nothing. Please try a different term.')
    end

    it 'narrows the results down to a range of publication dates' do
      get item_search_hub_path(hub, q: 'bookmarked', date_published_from: '03/01/2021', date_published_to: '03/31/2021')

      expect(response.body).to include(bookmark.title)

      get item_search_hub_path(hub, q: 'bookmarked', date_published_from: '04/01/2021', date_published_to: '04/30/2021')

      expect(response.body).not_to include(bookmark.title)
    end

    it 'answers in JSON too' do
      get item_search_hub_path(hub, q: 'bookmarked', format: :json)

      expect(response.media_type).to eq('application/json')
      expect(response.body).to include(bookmark.url)
    end
  end

  describe 'for the items of a day' do
    it 'lists what was published on that day' do
      get by_date_hub_path(hub, year: 2021, month: 3, day: 9)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(bookmark.title)
    end

    it 'lists nothing for a day without items' do
      get by_date_hub_path(hub, year: 2021, month: 3, day: 10)

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include(bookmark.title)
    end
  end

  describe 'for items related to an item' do
    it 'lists the items of the same hub that share its tags' do
      get related_hub_feed_feed_item_path(bookmark_hub_feed, bookmark)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(CGI.escapeHTML(feed_item.title))
      expect(response.body).not_to include(other_bookmark.title)
    end
  end

  describe 'for hubs' do
    it 'finds a hub by a word of its title' do
      get search_hubs_path(q: 'tracking')

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(hub.title)
      expect(response.body).not_to include(other_hub.title)
    end

    it 'says so when nothing matches' do
      get search_hubs_path(q: 'astronomy')

      expect(response.body).to include('Nothing. Please try a different term.')
    end
  end

  describe 'for users' do
    before { sign_in owner }

    it 'suggests the users whose name matches' do
      get users_search_autocomplete_path(term: tagger.username)

      expect(response.parsed_body).to eq(
        [{ 'label' => "#{tagger.username} (#{tagger.email})", 'value' => tagger.id }]
      )
    end

    it 'suggests a user by email address' do
      get users_search_autocomplete_path(term: tagger.email)

      expect(response.parsed_body.pluck('value')).to include(tagger.id)
    end

    it 'leaves out users who have not been approved' do
      newcomer = create(:confirmed_user, username: 'newcomer')
      index(newcomer)

      get users_search_autocomplete_path(term: 'newcomer')

      expect(newcomer.reload).not_to be_approved
      expect(response.parsed_body).to eq([])
    end
  end

  describe 'for the history of a hub' do
    it 'lists the retrievals of its feeds' do
      get retrievals_hub_path(hub)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(CGI.escapeHTML(hub_feed.feed.title))
    end
  end

  describe 'for the items of a remix feed' do
    it 'collects the items of its inputs' do
      get remix_items_path(remix.url_key)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(CGI.escapeHTML(feed_item.title))
      expect(response.body).not_to include(bookmark.title)
    end
  end
end
