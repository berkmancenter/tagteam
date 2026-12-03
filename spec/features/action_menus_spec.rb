# frozen_string_literal: true

require 'rails_helper'

# The menus that open in a popover next to an item, a tag or an input feed.
RSpec.describe 'Action menus', :javascript_errors, js: true do
  include_context 'a populated hub'

  def item_row(item)
    find('.feed-item', text: item.title)
  end

  def open_item_actions(item)
    item_row(item).find('.control').click
    expect(page).to have_css('.popover.control-popover')
  end

  context 'when the owner of the hub is signed in' do
    before do
      sign_in owner
      visit items_hub_path(hub)
    end

    it 'shows the actions of an item' do
      open_item_actions(bookmark)

      within('.popover.control-popover') do
        expect(page).to have_link('Add to a remix feed')
        expect(page).to have_link('Remove from a remix feed')
        expect(page).to have_link('Remove from this bookmarking collection')
        expect(page).to have_link('Copy the item to a hub')
        expect(page).to have_link('Remove the item from the hub')
        expect(page).to have_link('Original link', href: bookmark.url)
      end
    end

    it 'shows one menu at a time' do
      open_item_actions(bookmark)
      item_row(feed_item).find('.control').click

      expect(page).to have_css('.popover.control-popover', count: 1)
      expect(page).to have_css('.popover.control-popover', text: 'Add to a remix feed')
      expect(page).to have_no_css('.popover.control-popover', text: 'Remove from this bookmarking collection')
    end

    it 'closes the menu when its icon is clicked again' do
      open_item_actions(bookmark)
      item_row(bookmark).find('.control').click

      expect(page).to have_no_css('.popover')
    end

    it 'closes the menu on Escape' do
      open_item_actions(bookmark)
      find('body').send_keys(:escape)

      expect(page).to have_no_css('.popover')
    end

    it 'closes the menu on a click elsewhere on the page' do
      open_item_actions(bookmark)
      first('.breadcrumbs .separator').click

      expect(page).to have_no_css('.popover')
    end

    it 'adds an item to a remix feed' do
      remix
      open_item_actions(bookmark)
      click_link 'Add to a remix feed'

      within('.ui-dialog') do
        expect(page).to have_text('Remix feeds')
        click_link remix.title
        expect(page).to have_css('.dialog-notice', text: /\S/)
      end

      expect(page).to have_no_css('.popover')
      expect(remix.input_sources.where(item_source: bookmark, effect: 'add')).to exist
    end

    it 'removes an item from a remix feed' do
      open_item_actions(bookmark)
      click_link 'Remove from a remix feed'

      within('.ui-dialog') do
        click_link remix.title
        expect(page).to have_css('.dialog-notice', text: /\S/)
      end

      expect(remix.input_sources.where(item_source: bookmark, effect: 'remove')).to exist
    end

    it 'removes a bookmark from its collection after a confirmation' do
      open_item_actions(bookmark)
      accept_confirm('Are you sure?') { click_link 'Remove from this bookmarking collection' }

      expect(page).to have_text(%(Removed "#{bookmark.title}" from that bookmark collection))
      expect(bookmark_collection.feed_items.reload).not_to include(bookmark)
    end

    it 'keeps the bookmark when the confirmation is dismissed' do
      open_item_actions(bookmark)
      dismiss_confirm('Are you sure?') { click_link 'Remove from this bookmarking collection' }

      expect(bookmark_collection.feed_items.reload).to include(bookmark)
    end

    it 'shows the actions of a tag' do
      item_row(bookmark).find('a.tag', text: 'bookmarked').click

      within('.popover.control-popover') do
        expect(page).to have_css('.controls')
        expect(page).to have_link(href: hub_tag_show_path(hub, 'bookmarked'))
      end
    end

    it 'shows the actions of an input feed' do
      visit hub_hub_feeds_path(hub)
      first('a.control').click

      expect(page).to have_css('.popover.control-popover', text: 'Remove from hub')
    end
  end

  context 'when nobody is signed in' do
    before { visit items_hub_path(hub) }

    it 'offers the links of an item, but nothing that changes it' do
      open_item_actions(bookmark)

      within('.popover.control-popover') do
        expect(page).to have_link('Original link', href: bookmark.url)
        expect(page).to have_no_link('Add to a remix feed')
        expect(page).to have_no_link('Remove the item from the hub')
      end
    end
  end
end
