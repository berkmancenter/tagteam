# frozen_string_literal: true

require 'rails_helper'

# The form the bookmarklet opens in a window of its own.
RSpec.describe 'Bookmarklet form', :javascript_errors, js: true do
  include_context 'a populated hub'

  let(:url) { 'https://example.org/a-new-page' }

  def open_bookmarklet(attributes = {})
    visit bookmarklets_add_path(feed_item: { url: url, title: 'A new page' }.merge(attributes))
    expect(page).to have_css('body.bookmarklet')
  end

  # Typed key by key: the suggestions close when the field loses the focus,
  # which is how fill_in ends.
  def type_tags(text)
    find_field('Tags').click.send_keys(text)
  end

  # Waits until the editor has written the text to the field of the form.
  def type_description(text)
    editor = find('trix-editor')
    editor.click
    editor.send_keys(text)
    expect(page).to have_field('feed_item_description', visible: :all, with: /#{Regexp.escape(text)}/)
  end

  before { sign_in owner }

  it 'is filled in with what the bookmarklet sends' do
    open_bookmarklet(description: 'Selected text')

    expect(page).to have_field('Title', with: 'A new page')
    expect(page).to have_field('URL', with: url)
    expect(page).to have_css('trix-editor', text: 'Selected text')
    expect(page).to have_button('Add to TagTeam')
  end

  it 'loads the bookmark collections of the chosen hub' do
    open_bookmarklet

    expect(page).to have_select('Add to hub', selected: hub.title)
    expect(page).to have_select('To collection', options: [bookmark_collection.title])
  end

  it 'suggests tags of the hub and adds the chosen one to the list' do
    open_bookmarklet
    expect(page).to have_select('To collection', options: [bookmark_collection.title])
    type_tags('first, oa.')

    expect(page).to have_css('.ui-autocomplete .ui-menu-item', text: 'oa.tracked')

    find('.ui-autocomplete .ui-menu-item', text: 'oa.new').click

    expect(page).to have_field('Tags', with: 'first, oa.new, ')
  end

  it 'does not suggest tags before three characters are typed' do
    open_bookmarklet
    expect(page).to have_select('To collection', options: [bookmark_collection.title])
    type_tags('oa')

    expect(page).to have_field('Tags', with: 'oa')
    expect(page).to have_no_css('.ui-autocomplete .ui-menu-item')
  end

  it 'switches between the basic and the advanced fields' do
    open_bookmarklet

    expect(page).to have_no_field('Authors')

    click_link 'Advanced'

    expect(page).to have_field('Authors')
    expect(page).to have_no_field('Title')

    click_link 'Basics'

    expect(page).to have_field('Title')
  end

  it 'opens a date picker on the date fields' do
    open_bookmarklet
    find_field('Date published').click

    expect(page).to have_css('#ui-datepicker-div .ui-datepicker-calendar')

    within('#ui-datepicker-div') { click_link '15' }

    expect(find_field('Date published').value).to match(/\A\d{4}-\d{2}-15\z/)
  end

  it 'adds the page to the bookmark collection, with its tags' do
    open_bookmarklet
    expect(page).to have_select('To collection', options: [bookmark_collection.title])
    fill_in 'Tags', with: 'oa.new, from-the-bookmarklet'
    type_description('Worth reading.')
    click_button 'Add to TagTeam'

    expect(page).to have_text('Item added')

    item = FeedItem.find_by!(url: url)
    expect(item.title).to eq('A new page')
    expect(item.description).to include('Worth reading.')
    expect(bookmark_collection.feed_items.reload).to include(item)
    expect(item.all_tags_list_on(hub.tagging_key)).to include('oa.new', 'from-the-bookmarklet')
  end

  it 'offers to update a page that was bookmarked before' do
    open_bookmarklet(url: bookmark.url)

    expect(page).to have_button('Update TagTeam')
    expect(page).to have_field('Title', with: bookmark.title)
    expect(page).to have_css('.feed-item-existing-tags', text: 'bookmarked')
  end

  context 'when the hub reminds its taggers of an empty description' do
    before { hub.update!(bookmarklet_empty_description_reminder: true) }

    it 'asks before adding a page without a description' do
      open_bookmarklet
      expect(page).to have_select('To collection', options: [bookmark_collection.title])
      dismiss_confirm('Description is empty. Do you want to continue?') { click_button 'Add to TagTeam' }

      expect(page).to have_button('Add to TagTeam')
      expect(FeedItem.where(url: url)).not_to exist
    end

    it 'does not ask when there is a description' do
      open_bookmarklet
      expect(page).to have_select('To collection', options: [bookmark_collection.title])
      type_description('Worth reading.')
      click_button 'Add to TagTeam'

      expect(page).to have_text('Item added')
    end
  end
end
