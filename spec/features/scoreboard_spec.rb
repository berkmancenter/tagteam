# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Scoreboard', :javascript_errors, js: true do
  include_context 'a populated hub'

  before do
    hub.update!(enable_tag_scoreboard: true)
    sign_in owner
    visit scoreboard_hub_path(hub)
  end

  def tabs
    '.scoreboard .nav-tabs'
  end

  it 'starts with the taggers' do
    expect(page).to have_css("#{tabs} .nav-link.active", text: 'Users')
    expect(page).to have_css('#users-scoreboard', text: owner.username)
    expect(page).to have_no_css('#tags-scoreboard')
  end

  it 'switches to the tags and back' do
    within(tabs) { click_link 'Tags' }

    expect(page).to have_css("#{tabs} .nav-link.active", text: 'Tags')
    expect(page).to have_css('#tags-scoreboard', text: 'bookmarked')
    expect(page).to have_no_css('#users-scoreboard')

    within(tabs) { click_link 'Users' }

    expect(page).to have_css('#users-scoreboard', text: owner.username)
    expect(page).to have_no_css('#tags-scoreboard')
  end

  it 'reloads for another period when one is chosen' do
    select 'Past Day', from: 'criteria'

    expect(page).to have_current_path(/criteria=Past(\+|%20)Day/)
    expect(page).to have_select('criteria', selected: 'Past Day')
    expect(page).to have_css('#users-scoreboard', text: 'This hub currently has no users scoreboard.')
  end
end
