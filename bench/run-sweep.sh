#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${BASE_URL:-http://localhost:8080}"
DATA_INDEX_URL="${DATA_INDEX_URL:-http://localhost:8180/graphql}"
WAVES="${WAVES:-3}"
PAUSE_BETWEEN_WAVES="${PAUSE_BETWEEN_WAVES:-10}"
MAX_POLLS="${MAX_POLLS:-24}"
POLL_SECONDS="${POLL_SECONDS:-5}"

SIZES="${SIZES:-10 20 40 80 120 160 200}"

OUT_FILE="${OUT_FILE:-bench/sweep-results.csv}"

mkdir -p "$(dirname "$OUT_FILE")"
echo "run_id,wave_size,waves,pause_between_waves,result,convergence_seconds" > "$OUT_FILE"

for N in $SIZES; do
  RUN_ID="sweep-$(date +%Y%m%d%H%M%S)-${N}"
  echo
  echo "=== Running size ${N}, RUN_ID=${RUN_ID} ==="

  if ! k6 run \
    -e BASE_URL="$BASE_URL" \
    -e WORKFLOW_COUNT="$N" \
    -e WAVES="$WAVES" \
    -e PAUSE_BETWEEN_WAVES="$PAUSE_BETWEEN_WAVES" \
    -e RUN_ID="$RUN_ID" \
    bench/k6-fanin-burst.js
  then
    echo "${RUN_ID},${N},${WAVES},${PAUSE_BETWEEN_WAVES},K6_FAIL,na" >> "$OUT_FILE"
    continue
  fi

  START_TS="$(date +%s)"
  if RUN_ID="$RUN_ID" \
     DATA_INDEX_URL="$DATA_INDEX_URL" \
     WORKFLOW_COUNT="$N" \
     WAVES="$WAVES" \
     MAX_POLLS="$MAX_POLLS" \
     POLL_SECONDS="$POLL_SECONDS" \
     bench/check-data-index.sh
  then
    END_TS="$(date +%s)"
    ELAPSED=$((END_TS - START_TS))
    echo "${RUN_ID},${N},${WAVES},${PAUSE_BETWEEN_WAVES},PASS,${ELAPSED}" >> "$OUT_FILE"
  else
    echo "${RUN_ID},${N},${WAVES},${PAUSE_BETWEEN_WAVES},FAIL,timeout" >> "$OUT_FILE"
  fi
done

echo
echo "Results written to $OUT_FILE"
cat "$OUT_FILE"
