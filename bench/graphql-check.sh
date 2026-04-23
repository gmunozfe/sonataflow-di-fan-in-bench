#!/usr/bin/env bash
set -euo pipefail

DATA_INDEX_URL="${DATA_INDEX_URL:-http://localhost:8180/graphql}"
EXPECTED_MIN="${EXPECTED_MIN:-1}"

read -r -d '' PAYLOAD <<'EOF' || true
{
  "query": "query { ProcessInstances { id processId state } }"
}
EOF

RESP="$(curl -s -X POST "$DATA_INDEX_URL" \
  -H "Content-Type: application/json" \
  -d "$PAYLOAD")"

echo "$RESP"

COUNT="$(echo "$RESP" | grep -o '"processId"' | wc -l | tr -d ' ')"

echo "Found $COUNT process instances in Data Index"

if [ "$COUNT" -lt "$EXPECTED_MIN" ]; then
  echo "Expected at least $EXPECTED_MIN instances"
  exit 1
fi
