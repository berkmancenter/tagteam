#!/bin/bash
# The entry point of the production image: writes the settings file, prepares
# the database when asked to, and runs the command it is given.
set -euo pipefail

cd /app

# A config/tagteam.yml that is mounted into the container is used as it is.
if [ ! -f config/tagteam.yml ]; then
  ruby docker/production/settings.rb
fi

# Set for one service only, the application server: it creates the tables and
# the documentation in an empty database, and migrates one that has them.
if [ -n "${PREPARE_DATABASE:-}" ]; then
  bundle exec rails db:prepare
fi

exec "$@"
