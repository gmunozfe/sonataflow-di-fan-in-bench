#!/usr/bin/env bash
set -euo pipefail

DATA_INDEX_URL="${DATA_INDEX_URL:-http://localhost:8180/graphql}"
WORKFLOW_PREFIX="${WORKFLOW_PREFIX:-fanin}"
WORKFLOW_COUNT="${WORKFLOW_COUNT:-120}"
WAVES="${WAVES:-3}"
EXPECTED_TOTAL="${EXPECTED_TOTAL:-$((WORKFLOW_COUNT * WAVES))}"
EXPECTED_PER_WORKFLOW="${EXPECTED_PER_WORKFLOW:-$WAVES}"
EXPECT_COMPLETED="${EXPECT_COMPLETED:-true}"
POLL_SECONDS="${POLL_SECONDS:-5}"
MAX_POLLS="${MAX_POLLS:-24}"
RUN_ID="${RUN_ID:?RUN_ID is required}"

QUERY='{"query":"query { ProcessInstances { id processId state variables } }"}'

fetch_instances() {
  curl -s "$DATA_INDEX_URL" \
    -H 'Content-Type: application/json' \
    -d "$QUERY"
}

summarize() {
  jq \
    --arg prefix "$WORKFLOW_PREFIX" \
    --arg run_id "$RUN_ID" \
    '
    .data.ProcessInstances as $items
    | ($items | map(
        select(
          (.processId | test("^" + $prefix + "[0-9]{3}$"))
          and (
            (.variables.workflowdata.runId? // .variables.workflowdatainput.runId? // "") == $run_id
          )
        )
      )) as $fanin
    | {
        run_id: $run_id,
        unique_workflows: ($fanin | map(.processId) | unique | length),
        total_runs: ($fanin | length),
        completed_runs: ($fanin | map(select(.state == "COMPLETED")) | length),
        by_state: ($fanin | group_by(.state) | map({state: .[0].state, count: length})),
        per_workflow: (
          $fanin
          | group_by(.processId)
          | map({
              processId: .[0].processId,
              total: length,
              completed: (map(select(.state == "COMPLETED")) | length)
            })
          | sort_by(.processId)
        )
      }'
}

validate() {
  jq \
    --arg prefix "$WORKFLOW_PREFIX" \
    --arg run_id "$RUN_ID" \
    --argjson expected_total "$EXPECTED_TOTAL" \
    --argjson expected_per_workflow "$EXPECTED_PER_WORKFLOW" \
    --argjson workflow_count "$WORKFLOW_COUNT" \
    --arg expect_completed "$EXPECT_COMPLETED" \
    '
    .data.ProcessInstances as $items
    | ($items | map(
        select(
          (.processId | test("^" + $prefix + "[0-9]{3}$"))
          and (
            (.variables.workflowdata.runId? // .variables.workflowdatainput.runId? // "") == $run_id
          )
        )
      )) as $fanin
    | ($fanin | map(.processId) | unique) as $unique
    | ($fanin | group_by(.processId) | map({
        processId: .[0].processId,
        total: length,
        completed: (map(select(.state=="COMPLETED")) | length)
      })) as $per
    | ($per | map(select(.total != $expected_per_workflow))) as $bad_total
    | ($per | map(select(.completed != $expected_per_workflow))) as $bad_completed
    | ($fanin | map(select(.state == "COMPLETED")) | length) as $completed_runs
    | {
        ok:
          (
            ($unique | length) == $workflow_count
            and ($fanin | length) == $expected_total
            and ($bad_total | length) == 0
            and (
              ($expect_completed == "false")
              or ($completed_runs == $expected_total and ($bad_completed | length) == 0)
            )
          ),
        run_id: $run_id,
        unique_workflows: ($unique | length),
        total_runs: ($fanin | length),
        completed_runs: $completed_runs,
        expected_total: $expected_total,
        expected_per_workflow: $expected_per_workflow,
        workflows_with_wrong_total: $bad_total,
        workflows_with_wrong_completed: $bad_completed
      }'
}

echo "Checking Data Index at: $DATA_INDEX_URL"
echo "Run ID: $RUN_ID"
echo "Expected workflows: $WORKFLOW_COUNT"
echo "Expected total runs: $EXPECTED_TOTAL"
echo "Expected runs per workflow: $EXPECTED_PER_WORKFLOW"
echo "Expect completed: $EXPECT_COMPLETED"
echo

attempt=1
while [ "$attempt" -le "$MAX_POLLS" ]; do
  echo "Poll $attempt/$MAX_POLLS..."
  RESP="$(fetch_instances)"

  if echo "$RESP" | jq -e '.errors' >/dev/null 2>&1; then
    echo "GraphQL returned errors:"
    echo "$RESP" | jq .
    exit 2
  fi

  echo "$RESP" | summarize

  RESULT="$(echo "$RESP" | validate)"
  OK="$(echo "$RESULT" | jq -r '.ok')"

  if [ "$OK" = "true" ]; then
    echo
    echo "Validation passed:"
    echo "$RESULT" | jq .
    exit 0
  fi

  if [ "$attempt" -lt "$MAX_POLLS" ]; then
    echo
    echo "Not ready yet, waiting ${POLL_SECONDS}s..."
    sleep "$POLL_SECONDS"
  fi

  attempt=$((attempt + 1))
done

echo
echo "Validation failed after ${MAX_POLLS} polls:"
echo "$RESULT" | jq .
exit 1
