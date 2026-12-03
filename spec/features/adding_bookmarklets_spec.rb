require 'rails_helper'

RSpec.describe 'Adding Bookmarklets', js: true do
  let(:hub) { create(:hub) }

  # Cuprite cannot report the HTTP status of a window opened by the page, so
  # check what was rendered instead.
  def expect_bookmarklet_page
    expect(page).to have_css('body.bookmarklet')
    expect(page).to have_no_text('Internal Server Error')
  end

  it 'returns successfully when a tagger clicks on "Add to Tagteam"' do
    u = create(:confirmed_user)
    # Should be set by factory, but isn't.
    u.update(approved: true)
    hub.accepts_role!(:bookmarker, u)
    sign_in u
    visit taggers_hub_path(hub)
    page.switch_to_window(
      page.window_opened_by { find('a.btn', text: /Add to TagTeam/i).click() }
    )
    expect_bookmarklet_page
  end

  it 'returns successfully when an admin clicks on "Add to Tagteam"' do
    u = create(:confirmed_user, :superadmin)
    # Should be set by factory, but isn't.
    u.update(approved: true)
    sign_in u
    visit taggers_hub_path(hub)
    page.switch_to_window(
      page.window_opened_by { find('a.btn', text: /Add to TagTeam/i).click() }
    )
    expect_bookmarklet_page
  end
end
