# frozen_string_literal: true

require 'rails_helper'

module TagFilters
  RSpec.describe DestroyJob, type: :job do
    subject(:job) do
      described_class.perform_later(create(:add_tag_filter), create(:user))
    end

    it 'queues the job' do
      expect { job }.to have_enqueued_job(described_class)
    end
  end
end
