# frozen_string_literal: true

require 'rails_helper'

RSpec.describe FeedParser do
  def fixture(name)
    Rails.root.join('public/_tests', name).binread
  end

  context 'with an RSS 2.0 feed' do
    subject(:feed) { described_class.parse(fixture('djcp.rss')) }

    it 'reads the feed' do
      expect(feed.title).to eq('Dan Collis-Puro')
      expect(feed.link).to eq('http://blogs.law.harvard.edu/djcp')
      expect(feed.guid).to eq(feed.link)
      expect(feed.generator).to eq('WordPress')
      expect(feed.language).to eq('en')
      expect(feed.updated).to be_a(Time)
      expect(feed.items.size).to eq(10)
    end

    it 'reads the items' do
      item = feed.items.first

      expect(item.title).to be_present
      expect(item.link).to start_with('http://blogs.law.harvard.edu/djcp/')
      expect(item.guid).to be_present
      expect(item.author).to eq('djcp')
      expect(item.summary).to be_present
      expect(item.content).to include('<p>')
      expect(item.categories).to all(be_a(String)).and(be_present)
      expect(item.published).to be_a(Time)
      expect(item.updated).to eq(item.published)
    end
  end

  context 'with an Atom feed' do
    subject(:feed) { described_class.parse(fixture('doc.atom')) }

    it 'reads the feed and its items' do
      expect(feed.title).to be_present
      expect(feed.link).to start_with('http')
      expect(feed.guid).to be_present
      expect(feed.updated).to be_a(Time)
      expect(feed.items.size).to eq(10)
      expect(feed.items.first.link).to start_with('http')
      expect(feed.items.first.author).to be_present
      expect(feed.items.first.updated).to be_a(Time)
    end
  end

  context 'with an RSS 1.0 (RDF) feed' do
    subject(:feed) { described_class.parse(fixture('oa.africa.rss')) }

    it 'reads the Dublin Core elements' do
      item = feed.items.first

      expect(feed.items.size).to eq(10)
      expect(item.guid).to start_with('http')
      expect(item.categories).to include('oa.africa')
      expect(item.author).to be_present
      expect(item.published).to be_a(Time)
    end
  end

  context 'with a Twitter timeline' do
    subject(:feed) { described_class.parse(fixture('djcp_twitter.rss')) }

    it 'uses the hashtags of an item as its categories' do
      expect(feed.generator).to eq('Twitter')
      expect(feed.items.flat_map(&:categories)).not_to be_empty
      expect(feed.items.first.author).to eq('djcp')
    end
  end

  it 'keeps the markup of XHTML content' do
    feed = described_class.parse(<<~XML)
      <?xml version="1.0" encoding="utf-8"?>
      <feed xmlns="http://www.w3.org/2005/Atom" xml:lang="en">
        <title>Example</title>
        <link rel="self" href="http://example.com/feed.atom"/>
        <link rel="alternate" href="http://example.com/"/>
        <author><name>Feed Author</name></author>
        <entry>
          <title>An entry</title>
          <link href="http://example.com/1"/>
          <id>tag:example.com,2020:1</id>
          <updated>2020-01-02T03:04:05Z</updated>
          <author><name>Ann</name></author>
          <author><name>Bob</name></author>
          <contributor><name>Cy</name></contributor>
          <category term="one"/>
          <category term="two"/>
          <content type="xhtml"><div xmlns="http://www.w3.org/1999/xhtml"><p>Hello <b>world</b></p></div></content>
        </entry>
      </feed>
    XML
    item = feed.items.first

    expect(feed.link).to eq('http://example.com/')
    expect(feed.language).to eq('en')
    expect(feed.author).to eq('Feed Author')
    expect(item.content).to eq('<p>Hello <b>world</b></p>')
    expect(item.author).to eq('Ann, Bob')
    expect(item.contributor).to eq('Cy')
    expect(item.categories).to eq(%w[one two])
    expect(item.published).to eq(Time.utc(2020, 1, 2, 3, 4, 5))
  end

  it 'does not mistake the title and link of the feed image for those of the feed' do
    feed = described_class.parse(<<~XML)
      <rss version="2.0"><channel>
        <image><title>Logo</title><link>http://example.com/logo</link></image>
        <title>Example</title><link>http://example.com/</link>
        <item><title>One</title><guid>http://example.com/1</guid></item>
      </channel></rss>
    XML

    expect(feed.title).to eq('Example')
    expect(feed.link).to eq('http://example.com/')
    expect(feed.items.first.guid).to eq('http://example.com/1')
    expect(feed.items.first.link).to eq('')
  end

  it 'drops bytes that are not valid UTF-8' do
    feed = described_class.parse("<rss version=\"2.0\"><channel><title>Caf\xE9 \xFF feed</title></channel></rss>".b)

    expect(feed.title).to eq('Caf  feed')
  end

  it 'rejects documents that are not feeds' do
    expect { described_class.parse('<html><body>Hello</body></html>') }
      .to raise_error(FeedParser::ParseError)
  end
end
