#!/bin/bash

cd /app
bundle install
mkdir -p log tmp/pids
touch log/sidekiq.log
cp -n docker/database.yml config/database.yml
cp -n config/tagteam.yml.example config/tagteam.yml

# A previous container may have left PID files behind
rm -f tmp/pids/server.pid

bundle exec rake db:migrate
bundle exec rake sunspot:solr:start
# Sidekiq no longer daemonises itself or writes its own log file
bundle exec sidekiq -C config/sidekiq.yml -e development >> log/sidekiq.log 2>&1 &
bundle exec rails server --binding 0.0.0.0 --port 3000
