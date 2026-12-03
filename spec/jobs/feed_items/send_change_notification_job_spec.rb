# frozen_string_literal: true

require 'rails_helper'

module FeedItems
  RSpec.describe SendChangeNotificationJob, type: :job do
    subject(:job) do
      described_class.perform_later(
        changes: { 'title' => %w[old new] },
        current_user: create(:user),
        feed_item: create(:feed_item),
        hub: create(:hub)
      )
    end

    it 'queues the job' do
      expect { job }.to have_enqueued_job(described_class)
    end
  end
end
