# frozen_string_literal: true

# The query this function ran now lives in HubFeed#fetch_latest_feed_item.
# db/schema.rb cannot describe a function, so a database created from the
# schema (which is what db:migrate does with an empty database) did not have
# it.
class DropGetLatestFeedItemFunction < ActiveRecord::Migration[8.1]
  def up
    execute 'DROP FUNCTION IF EXISTS get_latest_feed_item(INTEGER)'
  end

  def down; end
end
