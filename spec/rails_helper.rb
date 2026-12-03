# frozen_string_literal: true

# This file is copied to spec/ when you run 'rails generate rspec:install'
ENV['RAILS_ENV'] ||= 'test'
require File.expand_path('../../config/environment', __FILE__)
# Prevent database truncation if the environment is production
abort('The Rails environment is running in production mode!') if Rails.env.production?
require 'spec_helper'
require 'rspec/rails'

# Rails 8 draws routes lazily in the test environment, but Devise only defines
# its controller helpers (current_user etc.) once the routes have been drawn.
Rails.application.reload_routes_unless_loaded

# Add additional requires below this line. Rails is not loaded until this point!
require 'capybara/cuprite'
require 'capybara/rspec'
require 'pundit/matchers'
require 'pundit/rspec'
require 'webmock/rspec'

Dir[Rails.root.join('spec/support/**/*.rb')].each { |f| require f }

# Requires supporting ruby files with custom matchers and macros, etc, in
# spec/support/ and its subdirectories. Files matching `spec/**/*_spec.rb` are
# run as spec files by default. This means that files in spec/support that end
# in _spec.rb will both be required and run as specs, causing the specs to be
# run twice. It is recommended that you do not name files matching this glob to
# end with _spec.rb. You can configure this pattern with the --pattern
# option on the command line or in ~/.rspec, .rspec or `.rspec-local`.
#
# The following line is provided for convenience purposes. It has the downside
# of increasing the boot-up time by auto-requiring all files in the support
# directory. Alternatively, in the individual `*_spec.rb` files, manually
# require only the support files necessary.
#
# Dir[Rails.root.join('spec', 'support', '**', '*.rb')].each { |f| require f }

# Fail fast if the test database has pending migrations.
#
# The test database has to be built with `rake db:migrate RAILS_ENV=test`
# (see docker/start_test.sh) rather than loaded from db/schema.rb: schema.rb
# cannot represent the get_latest_feed_item database function. That is why
# this does not use maintain_test_schema!, which would reload schema.rb.
ActiveRecord::Migration.check_all_pending!

Capybara.register_driver :cuprite do |app|
  Capybara::Cuprite::Driver.new(
    app,
    window_size: [1024, 768],
    js_errors: false,
    process_timeout: 30,
    timeout: 15,
    # Chrome refuses to start as root (e.g. inside Docker) with its sandbox on.
    browser_options: { 'no-sandbox' => nil }
  )
end

Capybara.javascript_driver = :cuprite
Capybara.server = :puma, { Silent: true }

RSpec.configure do |config|
  # Remove this line if you're not using ActiveRecord or ActiveRecord fixtures
  config.fixture_paths = [Rails.root.join('spec/fixtures')]

  # If you're not using ActiveRecord, or you'd prefer not to run each of your
  # examples within a transaction, remove the following line or assign false
  # instead of true.
  config.use_transactional_fixtures = false

  # RSpec Rails can automatically mix in different behaviours to your tests
  # based on their file location, for example enabling you to call `get` and
  # `post` in specs under `spec/controllers`.
  #
  # You can disable this behaviour by removing the line below, and instead
  # explicitly tag your specs with their type, e.g.:
  #
  #     RSpec.describe UsersController, :type => :controller do
  #       # ...
  #     end
  #
  # The different available types are documented in the features, such as in
  # https://relishapp.com/rspec/rspec-rails/docs
  config.infer_spec_type_from_file_location!

  # Filter lines from Rails gems in backtraces.
  config.filter_rails_from_backtrace!
  # arbitrary gems may also be filtered via:
  # config.filter_gems_from_backtrace("gem name")

  config.include ControllerHelpers, type: :controller
  config.include Capybara::DSL

  config.include Devise::Test::IntegrationHelpers
end
