#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${BASE_URL:-http://localhost:8080}"
DATA_INDEX_URL="${DATA_INDEX_URL:-http://localhost:8180/graphql}"
WORKFLOW_COUNT="${WORKFLOW_COUNT:-120}"
WAVES="${WAVES:-3}"
MAX_POLLS="${MAX_POLLS:-24}"
POLL_SECONDS="${POLL_SECONDS:-5}"

PAUSES="${PAUSES:-20 10 5 3 2 1 0}"

OUT_FILE="${OUT_FILE:-bench/pause-sweep-results.csv}"

mkdir -p "$(dirname "$OUT_FILE")"
echo "run_id,workflow_count,waves,pause_between_waves,result,convergence_seconds" > "$OUT_FILE"

for P in $PAUSES; do
  RUN_ID="pause-$(date +%Y%m%d%H%M%S)-p${P}"
  echo
  echo "=== Running pause ${P}s, RUN_ID=${RUN_ID} ==="

  K6_OK=true
  if ! k6 run \
    -e BASE_URL="$BASE_URL" \
    -e WORKFLOW_COUNT="$WORKFLOW_COUNT" \
    -e WAVES="$WAVES" \
    -e PAUSE_BETWEEN_WAVES="$P" \
    -e RUN_ID="$RUN_ID" \
    bench/k6-fanin-burst.js
  then
    K6_OK=false
  fi

  START_TS="$(date +%s)"
  CHECK_OK=true
  if ! RUN_ID="$RUN_ID" \
     DATA_INDEX_URL="$DATA_INDEX_URL" \
     WORKFLOW_COUNT="$WORKFLOW_COUNT" \
     WAVES="$WAVES" \
     MAX_POLLS="$MAX_POLLS" \
     POLL_SECONDS="$POLL_SECONDS" \
     bench/check-data-index.sh
  then
    CHECK_OK=false
  fi
  END_TS="$(date +%s)"
  ELAPSED=$((END_TS - START_TS))

  if [ "$K6_OK" = true ] && [ "$CHECK_OK" = true ]; then
    RESULT="PASS"
  elif [ "$K6_OK" = false ] && [ "$CHECK_OK" = true ]; then
    RESULT="K6_FAIL_BUT_INDEX_OK"
  elif [ "$K6_OK" = true ] && [ "$CHECK_OK" = false ]; then
    RESULT="K6_PASS_BUT_INDEX_FAIL"
  else
    RESULT="FAIL"
  fi

  if [ "$CHECK_OK" = true ]; then
    echo "${RUN_ID},${WORKFLOW_COUNT},${WAVES},${P},${RESULT},${ELAPSED}" >> "$OUT_FILE"
  else
    echo "${RUN_ID},${WORKFLOW_COUNT},${WAVES},${P},${RESULT},timeout" >> "$OUT_FILE"
  fi
done

echo
echo "Results written to $OUT_FILE"
cat "$OUT_FILE"
