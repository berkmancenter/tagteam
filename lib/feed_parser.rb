# frozen_string_literal: true

# Parses RSS 2.0, RSS 1.0 (RDF) and Atom documents into one common shape, so
# the rest of TagTeam does not have to care which format a feed uses.
#
#   feed = FeedParser.parse(xml)
#   feed.title
#   feed.items.each { |item| puts item.link, item.categories.inspect }
#
# A feed responds to: title, description, link, guid, language, generator,
# rights, updated, authors and author.
#
# An item responds to: title, link, guid, summary, content, rights, published,
# updated, authors, author, contributors, contributor and categories.
#
# Text values are never nil: a missing value is an empty string. Dates are Time
# objects in UTC, or nil when missing or unparseable.
#
# The parsers are built on Feedjira and sax-machine.
module FeedParser
  class ParseError < StandardError; end

  TWITTER_LINK = %r{https?://.*\.?twitter\.com}i
  HASHTAG = /#([^#\s]+)/

  def self.parse(xml)
    xml = normalize_encoding(xml.respond_to?(:read) ? xml.read : xml.to_s)
    parser = [Atom, Rss].detect { |candidate| candidate.able_to_parse?(xml) }
    raise ParseError, 'not a syndication feed in a supported format' if parser.nil?

    feed = Feedjira.parse(inline_xhtml(xml), parser: parser)
    feed.items.each { |item| item.feed = feed }
    feed
  end

  # The XML parser decodes a document according to its XML declaration. Most
  # feeds are UTF-8: drop the bytes of those that are not valid, because the
  # parser would stop at the first one.
  def self.normalize_encoding(xml)
    declared = xml.b[/\A[^<]*<\?xml[^>]*\bencoding=["']([\w.-]+)["']/i, 1]
    return xml unless declared.nil? || declared.casecmp?('utf-8')

    xml.dup.force_encoding(Encoding::UTF_8).scrub('')
  end

  # Atom text can be XHTML: child elements rather than escaped markup. Turn
  # it into escaped markup, so that it reaches us as one text value.
  def self.inline_xhtml(xml)
    return xml unless xml.match?(/type=["']xhtml["']/)

    document = Nokogiri::XML(xml)
    document.xpath('//*[@type="xhtml"]').each do |node|
      container = node.element_children.first
      node.content = container.inner_html if container
    end
    document.to_xml
  end

  def self.text(value)
    value.to_s.strip
  end

  def self.clean_list(*values)
    values.flatten.compact.map { |value| text(value) }.reject(&:empty?).uniq
  end

  # An Atom person construct.
  class Person
    include SAXMachine

    element :name
  end

  # Swallows an element whose children would otherwise be mistaken for
  # values of the feed: the image of an RSS feed has a title and a link too.
  class Ignored
    include SAXMachine
  end

  # Behaviour shared by the items of all formats.
  module Item
    extend ActiveSupport::Concern

    included do
      include SAXMachine
      include Feedjira::FeedEntryUtilities

      # The feed this item belongs to.
      attr_accessor :feed
    end

    def author
      authors.join(', ')
    end

    def contributor
      contributors.join(', ')
    end

    def updated
      @updated || @published
    end

    private

    # Twitter timelines carry their tags in the text of the item.
    def hashtags
      title.scan(HASHTAG).flatten
    end
  end

  class RssItem
    include Item

    element :title, as: :raw_title
    element :link, as: :raw_link
    element :description, as: :raw_summary
    element :'content:encoded', as: :raw_content
    element :author, as: :rss_author
    element :'dc:rights', as: :raw_rights
    element :pubDate, as: :published
    element :'dc:date', as: :published
    element :guid, as: :raw_guid
    elements :'dc:creator', as: :dc_creators
    elements :'dc:contributor', as: :dc_contributors
    elements :category, as: :rss_categories
    elements :'dc:subject', as: :dc_subjects
    # RSS 1.0 identifies an item by its rdf:about attribute.
    attribute :'rdf:about', as: :about

    def title
      FeedParser.text(raw_title)
    end

    def summary
      FeedParser.text(raw_summary)
    end

    def content
      FeedParser.text(raw_content)
    end

    def rights
      FeedParser.text(raw_rights)
    end

    def guid
      FeedParser.text(raw_guid || about)
    end

    def link
      FeedParser.text(raw_link)
    end

    def authors
      return [title.split(':').first.to_s] if feed&.generator == 'Twitter'

      FeedParser.clean_list(rss_author, dc_creators)
    end

    def contributors
      FeedParser.clean_list(dc_contributors)
    end

    def categories
      return hashtags if feed&.generator == 'Twitter'

      FeedParser.clean_list(rss_categories, dc_subjects)
    end
  end

  class AtomItem
    include Item

    element :title, as: :raw_title
    element :id, as: :raw_guid
    element :summary, as: :raw_summary
    element :content, as: :raw_content
    element :rights, as: :raw_rights
    element :published
    element :created, as: :published
    element :issued, as: :published
    element :updated
    element :modified, as: :updated
    element :link, as: :alternate_link, value: :href, with: { rel: 'alternate' }
    elements :link, as: :links, value: :href
    elements :author, as: :author_people, class: Person
    elements :contributor, as: :contributor_people, class: Person
    elements :category, as: :atom_categories, value: :term
    elements :'dc:subject', as: :dc_subjects

    def title
      FeedParser.text(raw_title)
    end

    def summary
      return title if feed&.generator == 'Twitter'

      FeedParser.text(raw_summary)
    end

    def content
      FeedParser.text(raw_content)
    end

    def rights
      FeedParser.text(raw_rights)
    end

    def guid
      FeedParser.text(raw_guid)
    end

    def link
      FeedParser.text(alternate_link || links.first)
    end

    def authors
      names = FeedParser.clean_list(author_people.map(&:name))
      return [names.first.to_s.split(' ').first.to_s] if feed&.generator == 'Twitter'

      names
    end

    def contributors
      FeedParser.clean_list(contributor_people.map(&:name))
    end

    def categories
      return hashtags if feed&.generator == 'Twitter'

      FeedParser.clean_list(atom_categories, dc_subjects)
    end
  end

  # Behaviour shared by the feeds of all formats.
  module Feed
    extend ActiveSupport::Concern

    included do
      include SAXMachine
      include Feedjira::FeedUtilities
    end

    def author
      authors.join(', ')
    end

    private

    def parse_time(value)
      Feedjira::Util::ParseTime.call(value) if value.present?
    end
  end

  # RSS 2.0 and RSS 1.0 (RDF).
  class Rss
    include Feed

    element :title, as: :raw_title
    element :description, as: :raw_description
    element :link, as: :raw_link
    element :language, as: :rss_language
    element :'dc:language', as: :dc_language
    element :generator, as: :raw_generator
    element :copyright
    element :'dc:rights', as: :dc_rights
    element :lastBuildDate, as: :last_build_date
    element :pubDate, as: :pub_date
    element :'dc:date', as: :dc_date
    element :managingEditor, as: :managing_editor
    elements :'dc:publisher', as: :dc_publishers
    # The image and text input of a feed have a title, link and description of
    # their own.
    element :image, class: Ignored
    element :textInput, class: Ignored
    element :textinput, class: Ignored
    elements :item, as: :items, class: RssItem

    alias entries items

    def self.able_to_parse?(xml)
      /<rss|<rdf/i.match?(xml)
    end

    def title
      FeedParser.text(raw_title)
    end

    def description
      FeedParser.text(raw_description)
    end

    def link
      FeedParser.text(raw_link)
    end
    alias guid link

    def language
      FeedParser.text(rss_language || dc_language)
    end

    # The application that produced the feed. Well known sources are named
    # consistently, whatever they put in the feed.
    def generator
      if raw_generator.to_s.match?(/wordpress\.org/i)
        'WordPress'
      elsif link.match?(/www\.delicious\.com/i)
        'Delicious'
      elsif link.match?(TWITTER_LINK)
        'Twitter'
      else
        FeedParser.text(raw_generator)
      end
    end

    def rights
      FeedParser.clean_list(copyright, dc_rights).join(' ')
    end

    def updated
      parse_time(last_build_date || pub_date || dc_date)
    end

    def authors
      FeedParser.clean_list(managing_editor, dc_publishers)
    end
  end

  class Atom
    include Feed

    element :title, as: :raw_title
    element :subtitle, as: :raw_description
    element :tagline, as: :raw_description
    element :id, as: :raw_guid
    element :generator, as: :raw_generator
    element :rights, as: :raw_rights
    element :updated, as: :raw_updated
    element :modified, as: :raw_updated
    element :link, as: :alternate_link, value: :href, with: { rel: 'alternate' }
    elements :link, as: :links, value: :href
    elements :author, as: :author_people, class: Person
    elements :contributor, as: :contributor_people, class: Person
    elements :entry, as: :items, class: AtomItem
    element :feed, as: :lang, value: :'xml:lang'

    alias entries items

    def self.able_to_parse?(xml)
      %r{<feed[^>]+xmlns\s?=\s?["'](https?://www\.w3\.org/2005/Atom|http://purl\.org/atom/ns\#)["'][^>]*>}.match?(xml)
    end

    def title
      FeedParser.text(raw_title)
    end

    def description
      FeedParser.text(raw_description)
    end

    def link
      FeedParser.text(alternate_link || links.first)
    end

    def guid
      FeedParser.text(raw_guid)
    end

    def language
      FeedParser.text(lang)
    end

    def generator
      if link.match?(/zotero\.org/)
        'Zotero'
      elsif link.match?(/wordpress\.com/)
        'WordPress'
      elsif link.match?(TWITTER_LINK)
        'Twitter'
      else
        FeedParser.text(raw_generator)
      end
    end

    def rights
      FeedParser.text(raw_rights)
    end

    def updated
      parse_time(raw_updated)
    end

    def authors
      FeedParser.clean_list(author_people.map(&:name))
    end
  end
end
