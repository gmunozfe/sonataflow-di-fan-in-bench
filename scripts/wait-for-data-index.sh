#!/usr/bin/env bash
set -euo pipefail

URL="${1:-http://localhost:8180/q/health}"
ATTEMPTS="${ATTEMPTS:-60}"

for i in $(seq 1 "$ATTEMPTS"); do
  if curl -fsS "$URL" >/dev/null 2>&1; then
    echo "Data Index is ready"
    exit 0
  fi
  echo "Waiting for Data Index... attempt $i/$ATTEMPTS"
  sleep 5
done

echo "Data Index did not become ready"
exit 1
