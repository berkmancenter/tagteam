# frozen_string_literal: true
require 'rails_helper'

RSpec.describe Feed, type: :model do
  it 'owns all taggings that come in from its URL'

  describe '#valid?' do
    # A new feed is downloaded and parsed when it is validated: these examples
    # answer for the servers.
    def feed_body(name)
      Rails.root.join('public/_tests', name).binread
    end

    def new_feed(feed_url)
      described_class.new(feed_url: feed_url).tap do |feed|
        # It waits a second before it follows a redirect.
        allow(feed).to receive(:sleep)
      end
    end

    it 'is given invalid feed_urls' do
      ['', 'htt', 'ftp://example.org/feed'].each do |feed_url|
        feed = new_feed(feed_url)

        expect(feed).not_to be_valid
        expect(feed.errors[:feed_url]).to include("doesn't look like a url")
      end
    end

    it 'is given a feed_url that cannot be downloaded' do
      stub_request(:get, 'http://example.org/asdf').to_return(status: 404)
      feed = new_feed('http://example.org/asdf')

      expect(feed).not_to be_valid
      expect(feed.errors[:feed_url].join).to include("couldn't be downloaded")
    end

    it 'is given the feed_url of something that is not a feed' do
      stub_request(:get, 'http://example.org/page').to_return(body: '<html><body><p>Hello</p></body></html>')
      feed = new_feed('http://example.org/page')

      expect(feed).not_to be_valid
      expect(feed.errors[:feed_url].join).to include("didn't look like a syndication feed")
    end

    it 'is given valid feed_urls' do
      stub_request(:get, 'http://example.org/djcp/feed/').to_return(body: feed_body('djcp.rss'))
      stub_request(:get, 'http://example.org/doc/feed/atom/').to_return(body: feed_body('doc.atom'))

      rss = new_feed('http://example.org/djcp/feed/')
      atom = new_feed('http://example.org/doc/feed/atom/')

      expect(rss).to be_valid
      expect(rss.title).to eq('Dan Collis-Puro')
      expect(rss.link).to eq('http://blogs.law.harvard.edu/djcp')
      expect(atom).to be_valid
      expect(atom.title).to be_present
    end

    it 'follows redirects' do
      stub_request(:get, 'http://example.org/djcp/feed')
        .to_return(status: 301, headers: { 'Location' => 'http://example.org/djcp/feed/' })
      stub_request(:get, 'http://example.org/djcp/feed/').to_return(body: feed_body('djcp.rss'))
      feed = new_feed('http://example.org/djcp/feed')

      expect(feed).to be_valid
      expect(feed).to have_received(:sleep).once
    end

    it 'gives up when the redirects do not end' do
      stub_request(:get, 'http://example.org/loop')
        .to_return(status: 302, headers: { 'Location' => 'http://example.org/loop' })
      feed = new_feed('http://example.org/loop')

      expect(feed).not_to be_valid
      expect(feed.errors[:feed_url].join).to include("couldn't be downloaded")
    end

    it 'works with SSL feeds' do
      stub_request(:get, 'https://example.org/djcp/feed/').to_return(body: feed_body('djcp.rss'))

      expect(new_feed('https://example.org/djcp/feed/')).to be_valid
    end

    it 'works with redirected SSL feeds' do
      stub_request(:get, 'http://example.org/djcp/feed/')
        .to_return(status: 302, headers: { 'Location' => 'https://example.org/djcp/feed/' })
      stub_request(:get, 'https://example.org/djcp/feed/').to_return(body: feed_body('djcp.rss'))

      expect(new_feed('http://example.org/djcp/feed/')).to be_valid
    end

    it 'does not download the feed of a record that exists already' do
      feed = create(:feed)
      feed.feed_url = 'http://example.org/never-requested'

      expect(feed).to be_valid
      expect(a_request(:get, 'http://example.org/never-requested')).not_to have_been_made
    end
  end
end
