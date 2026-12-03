# frozen_string_literal: true

# Caches the complete response of an action in Rails.cache:
#
#   caches_action :index, :show,
#                 unless: proc { current_user },
#                 expires_in: 15.minutes,
#                 cache_path: proc { request.fullpath }
#
# Only successful GET requests are cached. The +unless+ and +cache_path+ procs
# are evaluated in the controller; +cache_path+ defaults to the full request
# path. On a cache hit the action, and every callback declared after
# +caches_action+, is skipped.
module ActionCaching
  extend ActiveSupport::Concern

  class_methods do
    def caches_action(*actions, expires_in: nil, cache_path: nil, **conditions)
      around_action(only: actions, **conditions) do |_controller, action|
        serve_from_action_cache(expires_in: expires_in, cache_path: cache_path, &action)
      end
    end
  end

  private

  def serve_from_action_cache(expires_in:, cache_path:)
    return yield unless request.get? && perform_caching

    path = cache_path ? instance_exec(&cache_path) : request.fullpath
    key = ['action_cache', path, request.format.to_sym]

    if (cached = Rails.cache.read(key))
      render body: cached[:body], content_type: cached[:content_type]
      return
    end

    yield

    return unless response.status == 200

    Rails.cache.write(
      key,
      { body: response.body, content_type: response.content_type },
      expires_in: expires_in
    )
  end
end
