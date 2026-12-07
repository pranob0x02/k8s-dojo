#!/usr/bin/env bash
set -euo pipefail

echo "Pretend operator started. Watching CronTabs every 5 seconds."
echo "Press Ctrl+C to stop."
echo ""

while true; do
  rows=$(kubectl get crontabs -A \
    -o custom-columns=NAMESPACE:.metadata.namespace,NAME:.metadata.name,CRON:.spec.cronSpec \
    --no-headers 2>/dev/null || true)

  if [ -z "$rows" ]; then
    echo "[$(date +%H:%M:%S)] No CronTabs found. Still watching..."
  else
    while read -r row; do
      [ -z "$row" ] && continue
      echo "[$(date +%H:%M:%S)] Hello! I found this new rule: $row"
    done <<< "$rows"
  fi

  sleep 5
done
