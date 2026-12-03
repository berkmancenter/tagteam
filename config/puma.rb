# frozen_string_literal: true

# Puma configuration. Puma replaces Unicorn, which does not run on Ruby 4.
#
# Unicorn served one request at a time in each worker process. That model is
# kept here by default (one thread per worker), because the application has
# not been audited for thread safety. Set RAILS_MAX_THREADS to change it.
max_threads = Integer(ENV.fetch('RAILS_MAX_THREADS', 1))
min_threads = Integer(ENV.fetch('RAILS_MIN_THREADS', max_threads))
threads min_threads, max_threads

# Address to listen on. Set PUMA_BIND to use a UNIX socket instead, e.g.
# PUMA_BIND=unix:///path/to/tmp/sockets/puma.sock
if ENV['PUMA_BIND']
  bind ENV['PUMA_BIND']
else
  port ENV.fetch('PORT', 3000)
end

environment ENV.fetch('RAILS_ENV', 'development')

# Number of worker processes (the equivalent of Unicorn's worker_processes).
# Defaults to 2 in production and to a single, non-forking process elsewhere.
worker_count = Integer(
  ENV.fetch('WEB_CONCURRENCY') { ENV['RAILS_ENV'] == 'production' ? 2 : 0 }
)
if worker_count.positive?
  workers worker_count
  preload_app!
end

pidfile ENV['PIDFILE'] if ENV['PIDFILE']

# Allow puma to be restarted by the `rails restart` command.
plugin :tmp_restart
