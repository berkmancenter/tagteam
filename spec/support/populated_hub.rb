# frozen_string_literal: true

# A hub that has something in every part of the interface: an input feed with
# tagged items, a bookmark collection with one bookmark, hub-wide tag filters,
# a remix feed, an approved tag and a team.
#
# The users are `owner` (owns the hub), `tagger` (may add bookmarks) and
# `admin` (a superadmin).
RSpec.shared_context 'a populated hub' do
  let(:owner) { approved_user(username: 'olivia') }
  let(:tagger) { approved_user(username: 'tariq') }
  let(:admin) { approved_user(:superadmin, username: 'admin') }

  let(:hub) do
    create(:hub, :with_feed, :owned, owner: owner, title: 'Open Access Tracking Project',
                                     description: 'News about open access to research.')
  end
  let(:hub_feed) { hub.hub_feeds.detect { |hub_feed| !hub_feed.feed.bookmarking_feed? } }
  let(:feed_item) { hub_feed.feed.feed_items.order(:id).first }

  let(:bookmark_collection) { owner.get_default_bookmarking_bookmark_collection_for(hub.id) }
  let(:bookmark_hub_feed) { HubFeed.find_by!(hub: hub, feed: bookmark_collection) }
  let(:bookmark) do
    create(:feed_item, title: 'A bookmarked article about open access',
                       url: 'https://example.org/a-bookmarked-article',
                       description: 'Saved with the bookmarklet.', authors: 'Jane Doe')
  end

  let(:remix) do
    create(:republished_feed, hub: hub, title: 'Best of the hub', description: 'A remix of the hub')
  end

  # A user who can sign in. The factory sets `approved`, but creating a user
  # resets it, as it does when somebody signs up.
  def approved_user(*traits, **attributes)
    create(:confirmed_user, *traits, **attributes).tap { |user| user.update!(approved: true) }
  end

  def tag_named(name)
    ActsAsTaggableOn::Tag.find_or_create_by_name_normalized(name)
  end

  def own(user, record)
    user.has_role!(:owner, record)
    user.has_role!(:creator, record)
  end

  def hub_filter(factory, tag_name, attributes = {})
    filter = create(factory, attributes.merge(hub: hub, scope: hub, tag: tag_named(tag_name)))
    owner.has_role!(:creator, filter)
    filter.apply
    filter
  end

  before do
    tagger.has_role!(:bookmarker, hub)
    own(owner, hub_feed)

    bookmark_collection.feed_items << bookmark
    own(owner, bookmark)
    bookmark.add_tags(%w[oa.new bookmarked], hub.tagging_key, owner)

    hub_filter(:add_tag_filter, 'oa.tracked')
    hub_filter(:modify_tag_filter, 'uncategorized', new_tag: tag_named('misc'))
    hub_filter(:delete_tag_filter, 'spam')

    own(owner, remix)
    InputSource.create!(republished_feed: remix, item_source: hub_feed.feed, effect: 'add')

    HubApprovedTag.create!(hub: hub, tag: 'oa.new')
  end
end
