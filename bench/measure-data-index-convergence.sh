#!/usr/bin/env bash
set -euo pipefail

START_TS="$(date +%s)"
RUN_ID="${RUN_ID:?RUN_ID is required}"

if bench/check-data-index.sh; then
  END_TS="$(date +%s)"
  ELAPSED=$((END_TS - START_TS))
  echo "CONVERGENCE_SECONDS=${ELAPSED}"
else
  echo "CONVERGENCE_SECONDS=timeout"
  exit 1
fi
