# frozen_string_literal: true

require 'rails_helper'

module TaggingNotifications
  RSpec.describe SendNotificationJob, type: :job do
    subject(:job) do
      tag_filter = create(:add_tag_filter)

      described_class.perform_later(
        tag_filter.hub,
        [create(:feed_item)],
        [tag_filter],
        create(:user),
        [{ type: 'tags_added', values: [tag_filter.tag.name] }]
      )
    end

    it 'queues the job' do
      expect { job }.to have_enqueued_job(described_class)
    end
  end
end
