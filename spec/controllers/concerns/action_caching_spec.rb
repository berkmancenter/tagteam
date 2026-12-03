# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ActionCaching, type: :controller do
  include ActiveSupport::Testing::TimeHelpers

  controller(ActionController::Base) do
    include ActionCaching

    cattr_accessor :calls, default: 0

    caches_action :index, :show, :create,
                  unless: proc { params[:fresh] },
                  expires_in: 15.minutes
    caches_action :edit, cache_path: proc { "by-colour/#{params[:colour]}" }

    after_action :count_call

    def index
      respond_to do |format|
        format.html { render plain: "page #{params[:page]} (#{self.class.calls})" }
        format.json { render json: { calls: self.class.calls } }
      end
    end

    def show
      head :not_found
    end

    def create
      render plain: "created (#{self.class.calls})"
    end

    def edit
      render plain: "#{params[:colour]} #{params[:size]} (#{self.class.calls})"
    end

    private

    def count_call
      self.class.calls += 1
    end
  end

  let(:store) { ActiveSupport::Cache::MemoryStore.new }

  before do
    routes.draw do
      get 'index' => 'anonymous#index'
      get 'show' => 'anonymous#show'
      get 'create' => 'anonymous#create'
      post 'create' => 'anonymous#create'
      get 'edit' => 'anonymous#edit'
    end
    controller.class.calls = 0
    allow(Rails).to receive(:cache).and_return(store)
    allow(controller).to receive(:perform_caching).and_return(true)
  end

  def calls
    controller.class.calls
  end

  it 'serves the second request from the cache, without running the action' do
    get :index
    get :index

    expect(response.body).to eq('page  (0)')
    expect(calls).to eq(1)
  end

  it 'keeps the content type of the cached response' do
    get :index, format: :json
    get :index, format: :json

    expect(response.media_type).to eq('application/json')
    expect(response.parsed_body).to eq('calls' => 0)
  end

  it 'caches each path, with its query string, on its own' do
    get :index, params: { page: 1 }
    get :index, params: { page: 2 }

    expect(response.body).to eq('page 2 (1)')

    get :index, params: { page: 1 }

    expect(response.body).to eq('page 1 (0)')
    expect(calls).to eq(2)
  end

  it 'caches each format on its own' do
    get :index
    get :index, format: :json

    expect(response.parsed_body).to eq('calls' => 1)
  end

  it 'expires the entry after the given time' do
    get :index
    travel_to(16.minutes.from_now) { get :index }

    expect(response.body).to eq('page  (1)')
  end

  it 'does not cache when the condition says so' do
    get :index, params: { fresh: 1 }
    get :index, params: { fresh: 1 }

    expect(response.body).to eq('page  (1)')
    expect(calls).to eq(2)
  end

  it 'caches only GET requests' do
    post :create
    post :create

    expect(response.body).to eq('created (1)')
  end

  it 'caches only successful responses' do
    get :show
    get :show

    expect(response).to have_http_status(:not_found)
    expect(calls).to eq(2)
  end

  it 'uses the cache path it is given instead of the request path' do
    get :edit, params: { colour: 'red', size: 1 }
    get :edit, params: { colour: 'red', size: 2 }

    expect(response.body).to eq('red 1 (0)')

    get :edit, params: { colour: 'blue', size: 2 }

    expect(response.body).to eq('blue 2 (1)')
  end

  it 'does nothing when caching is turned off' do
    allow(controller).to receive(:perform_caching).and_return(false)

    get :index
    get :index

    expect(response.body).to eq('page  (1)')
  end
end
