# frozen_string_literal: true

require_relative 'boot'

require 'rails'
# Pick the frameworks the app uses (Active Storage, Action Mailbox, Action Text
# and Action Cable are not used).
require 'active_model/railtie'
require 'active_job/railtie'
require 'active_record/railtie'
require 'action_controller/railtie'
require 'action_mailer/railtie'
require 'action_view/railtie'
require 'rails/test_unit/railtie'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Tagteam
  class Application < Rails::Application
    # Initialize configuration defaults for the current Rails version.
    config.load_defaults 8.1

    tagteam_config = YAML.load_file("#{Rails.root}/config/tagteam.yml")
    tagteam_config.keys.collect do |k|
      Tagteam::Application.config.send("#{k}=", tagteam_config[k])
    end

    # Sidekiq 7+ no longer supports Redis namespaces. To isolate TagTeam's
    # keys on a shared Redis server, point redis_host at a dedicated database
    # number instead (e.g. redis://localhost:6379/1).
    Sidekiq.configure_server do |sidekiq_config|
      sidekiq_config.redis = { url: config.redis_host }
    end

    Sidekiq.configure_client do |sidekiq_config|
      sidekiq_config.redis = { url: config.redis_host }
    end

    ActsAsTaggableOn.tags_counter = false

    # Settings in config/environments/* take precedence over those specified here.
    # Application configuration should go into files in config/initializers
    # -- all .rb files in that directory are automatically loaded.

    # Autoload lib/, skipping the parts that are not autoloadable constants:
    # rake tasks, monkey patches loaded explicitly from initializers, and a
    # standalone script.
    config.autoload_lib(
      ignore: %w[tasks acts_as_taggable_on_extensions will_paginate parser_test.rb]
    )

    # Leave url(...) references in plain CSS files alone, as Sprockets 3 did.
    # Sprockets 4 otherwise resolves them against the asset load path, which
    # breaks the relative image URLs in vendored CSS such as the CKEditor skin
    # (url(icons.png) would become url(/icons.png)). This has to be set here
    # rather than in an initializer: sprockets-rails reads it before those run.
    config.assets.resolve_assets_in_css_urls = false

    # Set Time.zone default to the specified zone and make Active Record auto-convert to this zone.
    # Run "rake -D time" for a list of tasks for finding time zone names. Default is UTC.
    config.time_zone = 'America/New_York'

    # Configure sensitive parameters which will be filtered from the log file.
    config.filter_parameters += [:password, :password_confirmation, 'SHARED_KEY_FOR_TASKS']

    config.log_tags = [:uuid, :remote_ip, ->(_req) { Time.current.httpdate }]

    config.active_job.queue_adapter = :sidekiq
  end
end
