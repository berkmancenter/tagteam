# frozen_string_literal: true
# Helper methods for hub feeds
module HubFeedsHelper
  def hub_feed_updated(hub_feed)
    updated_at = hub_feed.fetch_latest_feed_item&.date_published || hub_feed.updated_at

    updated_at.to_date.to_fs(:long)
  end
end
