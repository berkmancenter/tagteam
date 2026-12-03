# frozen_string_literal: true

require 'rails_helper'

# Renders pages end to end (routing, controller, views and form builders).
RSpec.describe 'Pages', type: :request do
  let(:hub) { create(:hub, :with_feed, :owned) }
  let(:hub_feed) { hub.hub_feeds.first }

  describe 'feeds of a hub' do
    before { hub_feed.feed.feed_items.first.update!(date_published: Time.zone.local(2020, 1, 2, 3, 4, 5)) }

    it 'renders the items as RSS' do
      get items_hub_path(hub, format: :rss)

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq('application/rss+xml')
      expect(response.body).to include('<item>', '<pubDate>Thu, 02 Jan 2020')
    end

    it 'renders the items as Atom' do
      get items_hub_path(hub, format: :atom)

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq('application/atom+xml')
      expect(response.body).to include('<entry>')
    end

    it 'renders the items of one feed as RSS' do
      get hub_feed_feed_items_path(hub_feed, format: :rss)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('<item>', '<pubDate>Thu, 02 Jan 2020')
    end

    it 'renders the items as HTML' do
      get items_hub_path(hub)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(hub.title)
    end
  end

  describe 'forms' do
    it 'renders the hub contact form' do
      get contact_hub_path(hub)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('contact[rights][]')
    end

    it 'renders the validation errors of a new hub' do
      user = create(:confirmed_user)
      user.update!(approved: true)
      sign_in user

      post hubs_path, params: { hub: { title: '' } }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('is-invalid', 'invalid-feedback')
    end
  end

  describe 'account pages' do
    %w[/accounts/sign_in /accounts/sign_up /accounts/password/new
       /accounts/confirmation/new /accounts/unlock/new].each do |path|
      it "renders #{path}" do
        get path

        expect(response).to have_http_status(:ok)
      end
    end

    it 'renders the errors of an invalid registration' do
      post '/accounts', params: { user: { username: '', email: 'bad', password: 'x', password_confirmation: 'y' } }

      expect(response.body).to include('error_explanation')
    end
  end
end
