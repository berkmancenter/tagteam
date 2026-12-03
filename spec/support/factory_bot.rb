# frozen_string_literal: true

# FactoryBot 5+ builds (rather than creates) the associations of a built
# record by default. Keep the behaviour these specs were written against.
FactoryBot.use_parent_strategy = false

RSpec.configure do |config|
  config.include FactoryBot::Syntax::Methods

  # @TODO move to a rake task
  config.before(:suite) do
    if Rails.env.test?
      begin
        DatabaseCleaner.start
      ensure
        DatabaseCleaner.clean
      end
    else
      system("bundle exec rake factory_bot:lint RAILS_ENV='test'")
    end
  end
end
