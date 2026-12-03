# frozen_string_literal: true
class UpdateFeeds
  require 'sidekiq/api'
  include Sidekiq::Worker
  sidekiq_options queue: :updater, retry: false

  def self.display_name
    'Looking for new or changed feed items'
  end

  def perform
    return if other_updaters_running?

    feeds = HubFeed.need_updating
    feeds.find_each do |hf|
      begin
        hf.feed.update_feed
      rescue StandardError => e
        logger.error 'Can\'t update feed id ' + hf.feed.id.to_s
        logger.error e.inspect
        puts "PROBE #{e.class}: #{e.message[0,300]}"; puts e.backtrace.reject { |l| l.include?('/gems/') }.first(8)
      end
    end
  end

  def other_updaters_running?
    workers = Sidekiq::Workers.new
    workers.any? do |_process_id, _thread_id, work|
      work.job.jid != jid && work.queue == 'updater'
    end
  end
end
