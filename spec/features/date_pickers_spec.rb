# frozen_string_literal: true

require 'rails_helper'

# Date fields open a calendar (the jQuery UI date picker).
RSpec.describe 'Date pickers', :javascript_errors, js: true do
  include_context 'a populated hub'

  def calendar
    '#ui-datepicker-div'
  end

  context 'on the search form of a hub' do
    before { visit item_search_hub_path(hub, q: 'open') }

    it 'opens when a date field gets the focus' do
      expect(page).to have_no_css("#{calendar} .ui-datepicker-calendar")

      find_field('last_updated_from').click

      expect(page).to have_css("#{calendar} .ui-datepicker-calendar")
    end

    it 'writes the chosen day to the field and closes' do
      find_field('date_published_from').click
      within(calendar) { click_link '15' }

      expect(find_field('date_published_from').value).to match(/\d/)
      expect(find_field('date_published_from').value).to include('15')
      expect(page).to have_no_css("#{calendar} .ui-datepicker-calendar")
    end

    it 'moves to another month, and puts a day of that month in the field' do
      find_field('last_updated_to').click
      shown = find("#{calendar} select.ui-datepicker-month").value
      find("#{calendar} .ui-datepicker-prev").click

      expect(page).to have_no_select(class: 'ui-datepicker-month', with_selected: Date::ABBR_MONTHNAMES[shown.to_i + 1])
      expect(find_field('last_updated_to').value).to match(%r{\A\d{2}/\d{2}/\d{4}\z})
    end
  end

  context 'on the form of an item' do
    before do
      bookmark.update!(date_published: Time.zone.local(2021, 3, 9, 12))
      sign_in owner
      visit edit_hub_feed_feed_item_path(bookmark_hub_feed, bookmark)
    end

    it 'opens on the month of the date in the field' do
      find_field('Date published').click

      within(calendar) do
        expect(page).to have_select(class: 'ui-datepicker-month', selected: 'Mar')
        expect(page).to have_select(class: 'ui-datepicker-year', selected: '2021')
      end
    end

    it 'offers years long before the date in the field' do
      find_field('Date published').click

      expect(page).to have_css("#{calendar} select.ui-datepicker-year option", text: '1921', visible: :all)
    end

    it 'saves the date picked from the calendar' do
      find_field('Date published').click
      within(calendar) do
        find('select.ui-datepicker-year').select('2019')
        find('select.ui-datepicker-month').select('Jan')
        click_link '15'
      end

      expect(page).to have_field('Date published', with: '2019-01-15')

      click_button 'Update'

      expect(page).to have_no_css('trix-editor')
      expect(bookmark.reload.date_published.to_date).to eq(Date.new(2019, 1, 15))
    end
  end
end
