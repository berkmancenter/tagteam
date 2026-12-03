# frozen_string_literal: true

require 'rails_helper'

# Text areas are replaced with the Trix editor, which writes HTML back to them.
RSpec.describe 'Rich text editor', :javascript_errors, js: true do
  include_context 'a populated hub'

  context 'when editing an item' do
    before do
      sign_in owner
      visit edit_hub_feed_feed_item_path(bookmark_hub_feed, bookmark)
    end

    it 'takes the place of the description field' do
      expect(page).to have_css('trix-editor[input=feed_item_description]', text: 'Saved with the bookmarklet.')
      expect(page).to have_css('trix-toolbar')
      expect(page).to have_field('feed_item_description', visible: :hidden)
    end

    it 'writes what is typed to the field as HTML' do
      editor = find('trix-editor')
      editor.click
      find('trix-toolbar [data-trix-attribute=bold]').click
      editor.send_keys('Important')

      expect(page).to have_css('trix-editor strong', text: 'Important')
      expect(page).to have_field('feed_item_description', visible: :all, with: %r{<strong>Important</strong>})
    end

    it 'saves the edited description' do
      editor = find('trix-editor')
      editor.click
      editor.send_keys(' Edited in the browser.')
      expect(page).to have_field('feed_item_description', visible: :all, with: /Edited in the browser\./)
      click_button 'Update'

      expect(page).to have_no_css('trix-editor')
      expect(bookmark.reload.description).to include('Edited in the browser.')
    end

    it 'has no button for attaching files' do
      expect(page).to have_css('trix-toolbar [data-trix-attribute=bold]')
      expect(page).to have_no_css('trix-toolbar [data-trix-action=attachFiles]')
    end
  end

  context 'when a field is marked as plain text' do
    before do
      sign_in owner
      visit edit_hub_path(hub)
    end

    it 'leaves the field alone' do
      expect(page).to have_css('textarea#hub_description.noEditor')
      expect(page).to have_no_css('trix-editor')
    end
  end
end
