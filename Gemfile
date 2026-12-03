# frozen_string_literal: true

source 'https://rubygems.org'

ruby '4.0.10'

gem 'acl9', '~> 3.2'
gem 'active_interaction', '~> 5.5'
gem 'acts-as-taggable-on', '~> 13.0'
gem 'bootsnap', '~> 1.26', require: false
gem 'bootstrap-sass', '~> 3.4'
gem 'browser', '~> 6.2'
gem 'devise', '~> 5.0'
gem 'dotenv', '~> 3.2'
gem 'exception_notification', '~> 5.0'
gem 'feedjira', '~> 4.0'
gem 'font-awesome-rails', '~> 4.7'
gem 'formtastic', '~> 6.0'
gem 'formtastic-bootstrap', git: 'https://github.com/mjbellantoni/formtastic-bootstrap.git'
gem 'friendly_id', '~> 5.7'
gem 'haml-rails', '~> 3.1'
gem 'jquery-rails', '~> 4.6'
gem 'mail', '~> 2.9'
gem 'nokogiri', '~> 1.19'
gem 'non-stupid-digest-assets', '~> 1.0'
gem 'pg', '~> 1.7'
# Application server. Replaces Unicorn, whose kgio extension crashes on Ruby 4.
gem 'puma', '~> 8.1'
gem 'pundit', '~> 2.5'
gem 'rails', '~> 8.1.4'
gem 'recaptcha', '~> 5.21'
gem 'sanitize', '~> 7.0'
gem 'sassc-rails', '~> 2.1'
gem 'sidekiq', '~> 8.1'
gem 'skylight', '~> 7.2'
gem 'sprockets', '~> 4.4'
gem 'sprockets-rails', '~> 3.5'
gem 'sunspot_rails', '~> 2.7'
gem 'sunspot_solr', '~> 2.7'
gem 'terser', '~> 1.2'
gem 'whenever', '~> 1.1'
gem 'will_paginate', '~> 4.0'

group :development do
  gem 'brakeman', require: false
  gem 'haml_lint', require: false
  gem 'rubocop', require: false
  gem 'rubocop-rspec', require: false
  gem 'web-console', '~> 4.3'
end

group :development, :test do
  # debug/prelude makes the debugger available without starting a session at
  # boot (a running session intercepts fork, which hangs daemonising tasks
  # such as sunspot:solr:start).
  gem 'debug', '~> 1.11', require: 'debug/prelude'
  gem 'rspec-rails', '~> 8.1'
  gem 'sqlite3', '~> 2.10'
end

group :test do
  gem 'capybara', '~> 3.40'
  gem 'cuprite', '~> 1.0'
  gem 'database_cleaner-active_record', '~> 2.2'
  gem 'factory_bot_rails', '~> 6.5'
  gem 'launchy', '~> 3.1'
  gem 'pundit-matchers', '~> 4.0'
  gem 'shoulda-matchers', '~> 8.0'
  gem 'simplecov', require: false
  gem 'vcr', '~> 6.4'
  gem 'webmock', '~> 4.1'
end
