# frozen_string_literal: true

require 'rails_helper'

# Checks the pages of the application with axe-core against WCAG 2.x, levels A
# and AA (see spec/support/axe.rb).
RSpec.describe 'Accessibility', :accessibility, js: true do
  include_context 'a populated hub'

  # Visits each path and checks the page, reporting every page that fails
  # rather than stopping at the first one.
  def expect_accessible_pages(paths)
    aggregate_failures do
      paths.each do |path|
        visit path
        expect(page).to have_css('#content, .bookmarklet'), "#{path} did not render"
        expect(page).to be_accessible
      end
    end
  end

  def tag_path(name)
    hub_tag_show_path(hub, name)
  end

  context 'as a visitor' do
    it 'has accessible public pages' do
      expect_accessible_pages(
        [
          root_path,
          hubs_path,
          hub_path(hub),
          about_hub_path(hub),
          contact_hub_path(hub),
          search_hubs_path(q: 'open'),
          new_user_session_path,
          new_user_registration_path,
          new_user_password_path
        ]
      )
    end

    it 'has accessible item pages' do
      expect_accessible_pages(
        [
          items_hub_path(hub),
          items_hub_path(hub, view: 'grid'),
          hub_feed_feed_item_path(hub_feed, feed_item),
          hub_feed_feed_item_path(bookmark_hub_feed, bookmark),
          item_search_hub_path(hub, q: 'open'),
          by_date_hub_path(hub, year: Time.zone.today.year, month: Time.zone.today.month, day: Time.zone.today.day)
        ]
      )
    end

    it 'has accessible tag, feed and remix pages' do
      expect_accessible_pages(
        [
          hub_tags_path(hub),
          tag_path('oa.tracked'),
          hub_tag_filters_path(hub),
          hub_hub_feeds_path(hub),
          hub_hub_feed_path(hub, hub_feed),
          retrievals_hub_path(hub),
          hub_republished_feeds_path(hub),
          hub_republished_feed_path(hub, remix),
          taggers_hub_path(hub),
          team_hub_path(hub)
        ]
      )
    end

    it 'has an accessible "about" dialog' do
      visit root_path
      find('#meta_about').click

      expect(page).to have_css('.ui-dialog')
      expect(page).to be_accessible.within('.ui-dialog')
    end
  end

  context 'as the owner of a hub' do
    before { sign_in owner }

    it 'has accessible pages for working with items' do
      expect_accessible_pages(
        [
          root_path,
          my_hubs_path,
          items_hub_path(hub),
          hub_feed_feed_item_path(hub_feed, feed_item),
          about_hub_feed_feed_item_path(hub_feed, feed_item),
          edit_hub_feed_feed_item_path(bookmark_hub_feed, bookmark),
          hub_hub_feed_path(hub, bookmark_hub_feed),
          import_hub_feed_path(bookmark_hub_feed),
          hub_tags_path(hub),
          tag_path('oa.tracked'),
          hub_tags_approved_path(hub),
          scoreboard_hub_path(hub),
          statistics_hub_path(hub)
        ]
      )
    end

    it 'has accessible pages for managing the hub' do
      expect_accessible_pages(
        [
          new_hub_path,
          edit_hub_path(hub),
          settings_hub_path(hub),
          notifications_hub_path(hub),
          team_hub_path(hub),
          hub_tag_filters_path(hub),
          hub_hub_feeds_path(hub),
          edit_hub_hub_feed_path(hub, hub_feed),
          new_hub_republished_feed_path(hub),
          hub_republished_feed_path(hub, remix),
          edit_hub_republished_feed_path(hub, remix),
          custom_republished_feeds_hub_path(hub),
          new_hub_message_path(hub),
          edit_user_registration_path,
          export_import_path
        ]
      )
    end

    it 'has an accessible bookmarklet' do
      expect_accessible_pages(
        [
          bookmarklets_add_path(hub_id: hub.id,
                                feed_item: { url: 'https://example.org/new', title: 'A new page' })
        ]
      )
    end

    it 'has an accessible item actions menu' do
      visit items_hub_path(hub)
      first('.feed-item .control').click

      expect(page).to have_css('.popover.control-popover')
      expect(page).to be_accessible.within('.popover.control-popover')
    end

    it 'has an accessible filter dialog' do
      visit hub_tag_filters_path(hub)
      accept_confirm { first('.add_filter_control[data_type=AddTagFilter]').click }

      expect(page).to have_css('.ui-dialog #new_tag_for_filter')
      expect(page).to be_accessible.within('.ui-dialog')
    end
  end

  context 'as an administrator' do
    let(:documentation) { create(:documentation, description: '<p>Some <b>help</b> text.</p>') }

    before { sign_in admin }

    it 'has accessible administration pages' do
      expect_accessible_pages(
        [
          admin_root_path,
          admin_users_path,
          admin_hubs_path,
          admin_user_approvals_path,
          user_path(owner),
          documentation_path(documentation),
          edit_documentation_path(documentation)
        ]
      )
    end
  end
end
