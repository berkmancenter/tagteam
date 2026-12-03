# frozen_string_literal: true

require 'rails_helper'

# The field that looks users up by name, on the team page of a hub. The
# suggestions come from Solr: see spec/support/solr.rb.
RSpec.describe 'User autocomplete', :javascript_errors, :solr, js: true do
  include_context 'a populated hub'

  def suggestions
    '.ui-autocomplete .ui-menu-item'
  end

  # Typed key by key: the suggestions close when the field loses the focus,
  # which is how fill_in ends. Solr matches whole words: a name has to be
  # typed in full.
  def look_up(text)
    find_field('find_user_autocomplete').click.send_keys(text)
  end

  before do
    index(User.all)
    sign_in owner
    visit team_hub_path(hub)
  end

  it 'suggests users and adds the chosen one to the form' do
    expect(page).to have_button('add_roles', disabled: true)

    look_up(tagger.username)

    expect(page).to have_css(suggestions, text: "#{tagger.username} (#{tagger.email})")

    find(suggestions, text: tagger.username).click

    expect(page).to have_css('#user_id_container li', text: tagger.username)
    expect(page).to have_field('find_user_autocomplete', with: '')
    expect(page).to have_button('add_roles', disabled: false)
  end

  it 'takes a chosen user off the form again' do
    look_up(tagger.username)
    find(suggestions, text: tagger.username).click
    find('#user_id_container .search_select_control').click

    expect(page).to have_no_css('#user_id_container li')
    expect(page).to have_button('add_roles', disabled: true)
  end

  it 'suggests nothing before two characters are typed' do
    look_up('t')

    expect(page).to have_field('find_user_autocomplete', with: 't')
    expect(page).to have_no_css(suggestions)
  end
end
