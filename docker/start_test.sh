#!/bin/bash

cd /app
bundle install
mkdir -p log tmp/pids
cp -n docker/database.yml config/database.yml
cp -n config/tagteam.yml.example config/tagteam.yml

bundle exec rake db:migrate RAILS_ENV=test
bundle exec rake spec
