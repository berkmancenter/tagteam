#!/bin/bash
# Stands in for cron in a container: starts the recurring jobs of
# config/schedule.rb at the same intervals. The jobs themselves run in
# Sidekiq; this only puts them in its queues.
set -uo pipefail

cd /app

push() {
  bundle exec script/sidekiq_pusher.rb "$1" "$2" || echo "scheduler: could not queue $1" >&2
}

echo "scheduler: started"

while true; do
  now=$(date +%H:%M)

  case ${now#*:} in
    ?0) push ExpireFileCache file_cache ;;
  esac

  case ${now#*:} in
    00 | 30) push UpdateFeeds updater ;;
  esac

  # Once a day, at a quiet hour (the clock of a container is UTC).
  if [ "$now" = "08:10" ]; then
    bundle exec rails runner 'Feeds::ExpireFeedVisitorsJob.perform_later; Feeds::ProcessVisitorsJob.perform_later' ||
      echo "scheduler: could not queue the daily jobs" >&2
  fi

  # Until the next minute begins.
  sleep $((60 - 10#$(date +%S)))
done
