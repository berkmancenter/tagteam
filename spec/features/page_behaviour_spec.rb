# frozen_string_literal: true

require 'rails_helper'

# The smaller pieces of JavaScript behaviour on the pages of a hub.
RSpec.describe 'Page behaviour', :javascript_errors, js: true do
  include_context 'a populated hub'

  describe 'the navigation bar' do
    it 'opens "About" in a dialog that can be closed' do
      visit root_path
      click_link 'About', id: 'meta_about'

      expect(page).to have_css('.ui-dialog .ui-dialog-content')

      find('.ui-dialog-titlebar-close').click

      expect(page).to have_no_css('.ui-dialog')
    end

    it 'collapses on a narrow screen and opens with its button' do
      page.current_window.resize_to(600, 800)
      visit root_path

      expect(page).to have_no_link('Hubs', class: 'nav-link')

      find('.navbar-toggler').click

      expect(page).to have_link('Hubs', class: 'nav-link')
    ensure
      page.current_window.resize_to(1024, 768)
    end
  end

  describe 'the tags of a hub' do
    before { visit hub_tags_path(hub) }

    def shown_tags
      all('#tag-cloud li .tag').map(&:text)
    end

    it 'narrows the list down while a keyword is typed, and resets it' do
      total = shown_tags.size
      expect(total).to be > 3

      find_field('filter-by').click.send_keys('oa.')

      expect(page).to have_css('#tag-cloud li .tag', count: 2)
      expect(shown_tags).to contain_exactly('oa.new', 'oa.tracked')

      click_link 'Reset'

      expect(page).to have_css('#tag-cloud li .tag', count: total)
      expect(page).to have_field('filter-by', with: '')
    end

    it 'sorts the list by name' do
      select 'Alphabetical', from: 'sort-tags-by'
      select 'Ascending', from: 'sort-tags-direction'

      names = shown_tags
      expect(names).to eq(names.sort_by(&:downcase))

      select 'Descending', from: 'sort-tags-direction'

      expect(shown_tags).to eq(names.reverse)
    end

    it 'sorts the list by frequency' do
      select 'Frequency', from: 'sort-tags-by'
      select 'Ascending', from: 'sort-tags-direction'

      counts = all('#tag-cloud li .tag-count').map { |count| count.text.to_i }
      expect(counts).to eq(counts.sort)
      expect(counts.first).to be < counts.last
    end
  end

  describe 'the contact form of a hub' do
    before { visit contact_hub_path(hub) }

    it 'asks how somebody would like to collaborate only when they ask to' do
      expect(page).to have_no_css('.contact-rights')

      select 'Request to collaborate', from: 'Reason'

      expect(page).to have_css('.contact-rights', text: 'Feed remixer')

      select 'Question', from: 'Reason'

      expect(page).to have_no_css('.contact-rights')
    end
  end

  describe 'the taggers of a hub' do
    before { visit taggers_hub_path(hub) }

    it 'shows and hides the details of all bookmark collections' do
      expect(page).to have_css('.metadata', visible: :hidden)
      expect(page).to have_no_css('.metadata')

      find('.bookmark-collections-toggler').click

      expect(page).to have_css('.metadata')

      find('.bookmark-collections-toggler').click

      expect(page).to have_no_css('.metadata')
    end

    it 'shows the details of one bookmark collection' do
      first('.hub_feed_more_control').click

      expect(page).to have_css('.metadata', count: 1)
    end
  end

  describe 'the description of a tag' do
    before do
      sign_in owner
      visit hub_tag_show_path(hub, 'oa.new')
    end

    it 'is edited in place' do
      expect(page).to have_css('#readonly-tag-description.empty', text: 'Add a description')
      expect(page).to have_no_field('tag-description')

      find('#update-tag-description').click
      fill_in 'tag-description', with: 'New in open access'
      find('#submit-tag-description').click

      expect(page).to have_css('#readonly-tag-description', text: 'New in open access')
      expect(page).to have_no_field('tag-description')

      visit hub_tag_show_path(hub, 'oa.new')

      expect(page).to have_css('#readonly-tag-description', text: 'New in open access')
    end

    it 'is left as it was when editing is cancelled' do
      find('#update-tag-description').click
      fill_in 'tag-description', with: 'Not this'
      find('#cancel-tag-description').click

      expect(page).to have_css('#readonly-tag-description', text: 'Add a description')
      expect(page).to have_no_field('tag-description')
    end
  end

  describe 'the form for a message to the members of a hub' do
    before do
      sign_in owner
      visit new_hub_message_path(hub)
    end

    it 'needs no recipient when the message goes to all members' do
      expect(page).to have_field('message_to', disabled: false)

      check 'Email to all hub members'

      expect(page).to have_field('message_to', disabled: true)

      uncheck 'Email to all hub members'

      expect(page).to have_field('message_to', disabled: false)
    end

    it 'is sent without leaving the page' do
      check 'Email to all hub members'
      fill_in 'Subject', with: 'Hello'
      fill_in 'Body', with: 'A message for everybody.'
      click_button 'Submit'

      expect(page).to have_css('form.message-form', text: 'Your message has been sent.')
      expect(page).to have_current_path(new_hub_message_path(hub))
    end
  end

  describe 'help texts' do
    let!(:documentation) do
      create(:documentation, match_key: 'feed-item-about-tab', title: 'About an item',
                             description: '<p>Where an item <b>comes from</b>.</p>')
    end

    it 'open in a dialog' do
      visit hub_feed_feed_item_path(hub_feed, feed_item)
      find(".doc-control[href='#{documentation_path(documentation)}']").click

      expect(page).to have_css('.ui-dialog', text: 'Where an item comes from.')
      expect(page).to have_css('.ui-dialog .ui-dialog-title', text: 'About an item')
    end
  end

  describe 'the administration pages' do
    before do
      sign_in admin
      visit admin_root_path
    end

    it 'show the background jobs in a dialog' do
      allow(Sidekiq::Workers).to receive(:new).and_return([])
      allow(Sidekiq::Stats).to receive(:new).and_return(instance_double(Sidekiq::Stats, enqueued: 0))
      click_link 'Background Jobs'

      expect(page).to have_css('.ui-dialog #activity', text: 'No background jobs are currently running.')

      within('.ui-dialog-buttonpane') { click_button 'Close' }

      expect(page).to have_no_css('.ui-dialog')
    end

    it 'lock the whitelisted domains while every signup needs an approval' do
      checkbox = 'admin_setting_require_admin_approval_for_all'
      was_checked = find_field(checkbox).checked?

      find_field(checkbox).click

      expect(page).to have_css('div.domains.disabled', count: was_checked ? 0 : 1)
      expect(page).to have_css('div.domains input[readonly]', count: was_checked ? 0 : 1)
    end
  end
end
