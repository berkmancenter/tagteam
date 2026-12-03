# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ApiRendering, type: :controller do
  controller(ActionController::Base) do
    include ApiRendering

    # JSONP is JavaScript for other sites to load: the actions that offer it
    # are exempt from the check that forbids exactly that.
    skip_forgery_protection

    def index
      resource =
        case params[:resource]
        when 'relation' then Hub.order(:id)
        when 'record' then Hub.order(:id).first
        when 'empty' then []
        when 'plain' then { answer: 42 }
        else Hub.order(:id).to_a
        end

      options = { (params[:as] || 'json').to_sym => resource }
      options[:root] = params[:root] if params[:root]
      options[:status] = params[:status].to_sym if params[:status]

      render_for_api :default, options
    end
  end

  let!(:hub) { create(:hub, title: 'First hub') }

  def json
    response.parsed_body
  end

  describe 'JSON' do
    it 'wraps a collection in a root named after the model, in the plural' do
      get :index

      expect(response.media_type).to eq('application/json')
      expect(json.keys).to eq(['hubs'])
      expect(json['hubs']).to contain_exactly(include('id' => hub.id, 'title' => 'First hub'))
    end

    it 'does the same for a relation' do
      get :index, params: { resource: 'relation' }

      expect(json['hubs'].pluck('id')).to eq([hub.id])
    end

    it 'wraps one record in a root in the singular' do
      get :index, params: { resource: 'record' }

      expect(json.keys).to eq(['hub'])
      expect(json['hub']).to include('id' => hub.id)
    end

    it 'uses the root it is given' do
      get :index, params: { root: 'things' }

      expect(json.keys).to eq(['things'])
    end

    it 'falls back to a generic root when the collection is empty' do
      get :index, params: { resource: 'empty' }

      expect(json).to eq('records' => [])
    end

    it 'renders values that have no API template as they are' do
      get :index, params: { resource: 'plain' }

      expect(json).to eq('record' => { 'answer' => 42 })
    end

    it 'passes the other options on to render' do
      get :index, params: { status: 'accepted' }

      expect(response).to have_http_status(:accepted)
      expect(json.keys).to eq(['hubs'])
    end
  end

  describe 'JSONP' do
    it 'calls the callback with the JSON and the status code' do
      get :index, params: { callback: 'show' }

      expect(response.media_type).to eq('text/javascript')
      expect(response.body).to match(/\Ashow\(\{"hubs":\[\{.*\}\]\}, 200\)\z/)
    end

    it 'accepts a method of an object as the callback' do
      get :index, params: { callback: 'jQuery.cb_1' }

      expect(response.body).to start_with('jQuery.cb_1({')
    end

    it 'reports the status of the response to the callback' do
      get :index, params: { callback: 'show', status: 'accepted' }

      expect(response.body).to end_with(', 202)')
    end

    it 'ignores a callback that is not the name of a function' do
      get :index, params: { callback: 'alert(1);show' }

      expect(response.media_type).to eq('application/json')
      expect(json.keys).to eq(['hubs'])
    end
  end

  describe 'XML' do
    it 'renders a collection under a dasherized root in the plural' do
      get :index, params: { as: 'xml' }

      document = Nokogiri::XML(response.body)
      expect(response.media_type).to eq('application/xml')
      expect(document.root.name).to eq('hubs')
      expect(document.xpath('/hubs/hub/title').map(&:text)).to eq(['First hub'])
    end

    it 'dasherizes a root it is given' do
      get :index, params: { as: 'xml', root: 'feed_items' }

      expect(Nokogiri::XML(response.body).root.name).to eq('feed-items')
    end
  end
end
