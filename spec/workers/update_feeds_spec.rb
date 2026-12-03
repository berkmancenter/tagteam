# frozen_string_literal: true
require 'rails_helper'
require 'support/shared_context'
require 'support/tag_utils'

RSpec.describe UpdateFeeds, type: :worker do
  describe 'updating feeds' do
    include_context 'user owns a hub with a feed and items'

    # Adds a feed to the hub that is due for an update.
    def add_feed(feed_url)
      create(:feed, feed_url: feed_url).tap do |feed|
        create(:hub_feed, feed: feed, hub: @hub)
        feed.update!(next_scheduled_retrieval: 1.day.ago)
      end
    end

    it 'continues the process after an error in one of the feeds' do
      VCR.use_cassette('update_feeds') do
        expect(@hub.feed_items.count).to eq(10)
        # The feed that fails is the first one the worker gets to.
        feed_broken = add_feed('http://peterh.info/test_ok.xml?copy=0')
        feed_ok = add_feed('http://www.reddit.com/r/news/.rss?copy=0')
        @hub.feed_items.destroy_all

        expect(@hub.feed_items.count).to eq(0)

        # Its server now answers with something that is not a feed.
        stub_request(:get, 'http://peterh.info/not_a_feed.xml?copy=0')
          .to_return(body: '<html><body><p>Not found</p></body></html>')
        feed_broken.update!(feed_url: 'http://peterh.info/not_a_feed.xml?copy=0')

        described_class.perform_async

        expect(@hub.feed_items.count).to eq(25)
        expect(feed_ok.feed_items.count).to eq(25)
        expect(feed_ok.feed_retrievals.first).to have_attributes(success: true, status_code: '200')
        expect(feed_broken.feed_retrievals.first).to have_attributes(success: false, status_code: "couldn't parse")
      end
    end

    it 'continues the process when updating one of the feeds raises an error' do
      VCR.use_cassette('update_feeds') do
        feed_broken = add_feed('http://peterh.info/test_ok.xml?copy=0')
        feed_ok = add_feed('http://www.reddit.com/r/news/.rss?copy=0')
        @hub.feed_items.destroy_all
        allow_any_instance_of(Feed).to receive(:update_feed).and_wrap_original do |original, *arguments|
          raise 'Something went wrong' if original.receiver.id == feed_broken.id

          original.call(*arguments)
        end

        described_class.perform_async

        expect(feed_ok.feed_items.count).to eq(25)
      end
    end

    # The recorded feed has no <link> of its own, which RSS requires, and
    # neither has the last of its 48 items.
    it 'takes the items it can use from a feed that is not valid RSS' do
      VCR.use_cassette('update_feeds') do
        feed = add_feed('http://peterh.info/test_ok.xml?copy=0')
        @hub.feed_items.destroy_all
        feed.update!(feed_url: 'http://peterh.info/test_broken.xml?copy=0')

        described_class.perform_async

        expect(feed.feed_items.count).to eq(47)
        expect(feed.feed_items.where(url: [nil, ''])).to be_empty
        expect(feed.feed_retrievals.first).to have_attributes(success: true, status_code: '200')
      end
    end
  end
end
