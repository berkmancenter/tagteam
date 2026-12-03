# frozen_string_literal: true

require 'rails_helper'

# The dialog that asks for the tags of a new hub-wide filter.
RSpec.describe 'Tag filter dialog', :javascript_errors, js: true do
  include_context 'a populated hub'

  before do
    sign_in owner
    visit hub_tag_filters_path(hub)
  end

  def open_dialog(filter_type)
    accept_confirm('Are you sure?') { find(".add_filter_control[data_type=#{filter_type}]").click }
    expect(page).to have_css('.ui-dialog #new_tag_for_filter')
  end

  # Typed key by key: the suggestions close when the field loses the focus,
  # which is how fill_in ends.
  def type_tag(text, field: 'new_tag_for_filter')
    find_field(field).click.send_keys(text)
  end

  def submit_dialog
    within('.ui-dialog') { click_button 'Submit' }
  end

  # Adding a tag to every item of the hub asks once more.
  def submit_dialog_and_confirm
    accept_confirm('Are you sure you want to add a filter to all feed items?') { submit_dialog }
  end

  def filter_rows
    '.hub_tag_filters li'
  end

  it 'lists the filters of the hub' do
    expect(page).to have_css(filter_rows, count: 3)
    expect(page).to have_css(filter_rows, text: 'oa.tracked')
  end

  it 'does not open when the confirmation is dismissed' do
    dismiss_confirm('Are you sure?') { find('.add_filter_control[data_type=AddTagFilter]').click }

    expect(page).to have_no_css('.ui-dialog')
  end

  it 'suggests tags of the hub while typing' do
    open_dialog('AddTagFilter')
    type_tag('oa.')

    expect(page).to have_css('.ui-autocomplete .ui-menu-item', text: 'oa.new')

    find('.ui-autocomplete .ui-menu-item', text: 'oa.new').click

    expect(page).to have_field('new_tag_for_filter', with: 'oa.new')
  end

  it 'shows the suggestions on top of the dialog, not inside it' do
    open_dialog('AddTagFilter')
    type_tag('oa.')

    expect(page).to have_css('body > .ui-autocomplete .ui-menu-item', text: 'oa.new')
    expect(page).to have_no_css('.ui-dialog .ui-autocomplete')
  end

  it 'adds a filter that adds a tag' do
    open_dialog('AddTagFilter')
    fill_in 'new_tag_for_filter', with: 'reviewed'
    submit_dialog_and_confirm

    expect(page).to have_css(filter_rows, count: 4)
    expect(page).to have_css(filter_rows, text: 'reviewed')
    expect(AddTagFilter.where(hub: hub, tag: tag_named('reviewed'))).to exist
  end

  it 'adds a filter when Enter is pressed in the field' do
    open_dialog('AddTagFilter')
    fill_in 'new_tag_for_filter', with: 'reviewed'
    accept_confirm { find('#new_tag_for_filter').send_keys(:enter) }

    expect(page).to have_css(filter_rows, text: 'reviewed')
  end

  it 'adds a filter that replaces a tag with another one' do
    open_dialog('ModifyTagFilter')
    fill_in 'modify_tag_for_filter', with: 'bookmarked'
    fill_in 'new_tag_for_filter', with: 'saved'
    submit_dialog

    expect(page).to have_css(filter_rows, count: 4)
    expect(ModifyTagFilter.where(hub: hub, tag: tag_named('bookmarked'), new_tag: tag_named('saved'))).to exist
  end

  it 'adds a filter that removes a tag' do
    open_dialog('DeleteTagFilter')
    fill_in 'new_tag_for_filter', with: 'bookmarked'
    submit_dialog

    expect(page).to have_css(filter_rows, count: 4)
    expect(DeleteTagFilter.where(hub: hub, tag: tag_named('bookmarked'))).to exist
  end

  it 'adds nothing when the dialog is cancelled' do
    open_dialog('AddTagFilter')
    fill_in 'new_tag_for_filter', with: 'reviewed'
    within('.ui-dialog') { click_button 'Cancel' }

    expect(page).to have_no_css('.ui-dialog')
    expect(page).to have_css(filter_rows, count: 3)
    expect(TagFilter.where(hub: hub).count).to eq(3)
  end

  it 'removes a filter after a confirmation' do
    within(filter_rows, text: 'spam') do
      accept_confirm { find('a[data-method=delete]').click }
    end

    expect(page).to have_css(filter_rows, count: 2)
    expect(page).to have_no_css(filter_rows, text: 'spam')
    expect(DeleteTagFilter.where(hub: hub)).not_to exist
  end
end
