# Sonataflow with DataIndex - Fan-in Benchmark

Benchmark project for testing **SonataFlow fan-in behavior** against a **standalone Data Index** with **PostgreSQL**.

## Goal

This project evaluates how a single Data Index behaves when **many different workflows** send events to it at nearly the same time.

Main scenario:

- standalone **Data Index**
- **PostgreSQL** backing Data Index
- **runtime persistence** enabled
- **120 different workflows**
- workflows triggered in synchronized **waves**
- validation through **GraphQL queries** to Data Index

## What it measures

The benchmark focuses on:

- workflow execution success
- event delivery to Data Index
- Data Index convergence time
- behavior under repeated waves
- saturation / soft inflection points

## Project structure

```text
bench/
  k6-fanin-burst.js
  check-data-index.sh
  run-sweep.sh
  run-pause-sweep.sh
  plot-bench-results.py

scripts/
  generate_workflows.py

src/main/resources/workflows/
  fanin001.sw.json
  ...
  fanin120.sw.json
````

## Requirements

* Java 21
* Maven
* Docker / Docker Compose
* Python 3
* k6
* jq
* curl

## Start infrastructure

This project runs these services with Docker Compose:

* `runtime-postgres`
* `data-index-postgres`
* `redpanda`
* `data-index`

Start them with:

```bash
docker compose up -d
```

## Run the SonataFlow app

The SonataFlow application is started locally:

```bash
java -jar target/quarkus-app/quarkus-run.jar
```

## Run a basic benchmark

Example:

```bash
RUN_ID=test-001 k6 run \
  -e BASE_URL=http://localhost:8080 \
  -e WORKFLOW_COUNT=120 \
  -e WAVES=3 \
  -e PAUSE_BETWEEN_WAVES=10 \
  -e RUN_ID=test-001 \
  bench/k6-fanin-burst.js
```

## Validate in Data Index

Check that all workflow instances arrived and completed:

```bash
RUN_ID=test-001 WORKFLOW_COUNT=120 WAVES=3 bench/check-data-index.sh
```

## Sweep workflow count

To find the workflow-count limit:

```bash
SIZES="10 20 40 80 120 160 200" \
WAVES=3 \
PAUSE_BETWEEN_WAVES=10 \
bench/run-sweep.sh
```

Results are written to:

```text
bench/sweep-results.csv
```

## Sweep pause between waves

To study convergence vs pause interval:

```bash
WORKFLOW_COUNT=120 \
WAVES=10 \
PAUSES="3 2 1 0" \
bench/run-pause-sweep.sh
```

Results are written to:

```text
bench/pause-sweep-results.csv
```

## Plot results

Generate charts from CSV results:

```bash
python3 bench/plot-bench-results.py
```

## Current benchmark intent

This repository is intended to help answer questions like:

* How many workflows can fan in to one Data Index before instability appears?
* What pause between waves gives the best convergence behavior?
* Where does the system begin to degrade, even if it still passes functionally?

## Notes

* Data Index validation is done through GraphQL.
* Each benchmark run uses a `RUN_ID` so results can be isolated.
* This project is focused on **Data Index fan-in**, not general workflow business logic complexity.


