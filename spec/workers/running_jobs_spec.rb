# frozen_string_literal: true

require 'rails_helper'
require 'sidekiq/api'

# UpdateFeeds and ExpireFileCache skip their work when another job is already
# busy on the same queue, which they find out through Sidekiq's API.
RSpec.describe 'Workers that check for running jobs' do
  def running(queue:, jid:, klass:)
    work = Sidekiq::Work.new(
      'host:1:abc', 'tid',
      'queue' => queue,
      'run_at' => Time.now.to_i,
      'payload' => Sidekiq.dump_json('class' => klass, 'jid' => jid, 'args' => [])
    )
    ['host:1:abc', 'tid', work]
  end

  def stub_running(*works)
    allow(Sidekiq::Workers).to receive(:new).and_return(works)
  end

  describe UpdateFeeds do
    subject(:worker) { described_class.new.tap { |w| w.jid = 'mine' } }

    it 'detects another updater' do
      stub_running(running(queue: 'updater', jid: 'other', klass: 'UpdateFeeds'))
      expect(worker.other_updaters_running?).to be true
    end

    it 'ignores itself and jobs on other queues' do
      stub_running(
        running(queue: 'updater', jid: 'mine', klass: 'UpdateFeeds'),
        running(queue: 'file_cache', jid: 'other', klass: 'ExpireFileCache')
      )
      expect(worker.other_updaters_running?).to be false
    end
  end

  describe ExpireFileCache do
    subject(:worker) { described_class.new.tap { |w| w.jid = 'mine' } }

    it 'detects another expirer' do
      stub_running(running(queue: 'file_cache', jid: 'other', klass: 'ExpireFileCache'))
      expect(worker.other_expirers_running?).to be true
    end

    it 'ignores itself and jobs on other queues' do
      stub_running(
        running(queue: 'file_cache', jid: 'mine', klass: 'ExpireFileCache'),
        running(queue: 'updater', jid: 'other', klass: 'UpdateFeeds')
      )
      expect(worker.other_expirers_running?).to be false
    end
  end
end

RSpec.describe HubsController, type: :controller do
  describe 'GET background_activity' do
    it 'describes the running jobs' do
      work = Sidekiq::Work.new(
        'host:1:abc', 'tid',
        'queue' => 'updater',
        'run_at' => 30.seconds.ago.to_i,
        'payload' => Sidekiq.dump_json('class' => 'UpdateFeeds', 'jid' => 'abc', 'args' => [])
      )
      allow(Sidekiq::Workers).to receive(:new).and_return([['host:1:abc', 'tid', work]])
      allow(Sidekiq::Stats).to receive(:new).and_return(instance_double(Sidekiq::Stats, enqueued: 3))

      stub_sign_in create(:confirmed_user, :superadmin)

      get :background_activity, format: :json

      body = JSON.parse(response.body)
      expect(response).to be_successful
      expect(body['queued']).to eq(3)
      expect(body['running'].first['description']).to eq(UpdateFeeds.display_name)
    end
  end
end
