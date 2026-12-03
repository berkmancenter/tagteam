# frozen_string_literal: true

require 'rails_helper'

module Feeds
  RSpec.describe StoreFeedVisitorJob, type: :job do
    subject(:job) do
      described_class.perform_later('/hubs/1/items.rss', 'rss', '127.0.0.1', 'Mozilla/5.0')
    end

    it 'queues the job' do
      expect { job }.to have_enqueued_job(described_class)
        .on_queue('subscribers')
    end
  end
end
