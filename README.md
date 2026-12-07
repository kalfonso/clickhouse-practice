# ClickHouse Practice Course

A hands-on course for backend, platform, and site reliability engineers responsible for designing, optimizing, scaling, and operating ClickHouse clusters in production.

---

## Course Objectives

By working through this repository, you will master:
1. **Columnar Storage & Indexing Internals:** Sparse primary indexes (`ORDER BY`), granule pruning (`EXPLAIN indexes = 1`), and secondary data skipping indexes.
2. **Query & Write-Path Optimization:** Eliminating `FINAL` bottlenecks, using probabilistic sketches (`uniqCombined`), shifting JSON parsing to ingestion via `MATERIALIZED` columns, replacing multi-table joins with in-memory Dictionaries, and building incremental rollups with `AggregatingMergeTree` + Materialized Views.
3. **Kubernetes Operations & Reliability:** Deploying ClickHouse Keeper and multi-shard/multi-replica clusters via the Altinity ClickHouse Operator, preventing container `OOMKilled` restarts, configuring spill-to-disk thresholds, and tuning Linux worker nodes (`THP` and `task_delayacct`).
4. **Observability & Incident Triage:** Monitoring the five silent failure signals with Prometheus and Grafana, profiling slow query families via `normalized_query_hash`, and executing L2/L3 recovery runbooks.
5. **Capacity Planning & Zero-Downtime Migrations:** Calculating hardware sizing (including copy-on-write merge disk headroom and S3 tiered storage) and validating parity during live cutovers.

---

## Local Lab Setup (Two-Phase Progression)

To keep your focus on ClickHouse internals before introducing distributed cluster orchestration, the course is divided into two setup phases.

### Phase 1: Single-Node Docker Setup (Modules 1–2)
Start a single ClickHouse container in seconds on macOS, Linux, or Windows:

```bash
docker run -d \
  --name clickhouse-lab \
  --ulimit nofile=262144:262144 \
  -p 8123:8123 \
  -p 9000:9000 \
  clickhouse/clickhouse-server:latest
```

Connect to the interactive CLI or execute a `.sql` file directly:

```bash
# Interactive CLI (displays exact rows read, bytes processed, and peak memory per query)
docker exec -it clickhouse-lab clickhouse-client

# Run a SQL script file
docker exec -i clickhouse-lab clickhouse-client --multiquery < module-1-indexes/skipping_indexes_ddl.sql
```

*(Optional)* Open the built-in browser SQL console at `http://localhost:8123/play`.

---

### Phase 2: Kubernetes + Altinity Operator Setup (Modules 3–8)
For distributed tables, replication, ClickHouse Keeper quorum drills, and observability, use any local Kubernetes distribution (Docker Desktop Kubernetes, OrbStack, Minikube, or Kind):

```bash
# 1. Install the Altinity ClickHouse Operator
bash module-3-k8s-and-cloud-ops/00_install_operator.sh

# 2. Deploy the 3-node ClickHouse Keeper quorum and 2x2 ClickHouse cluster
kubectl apply -f module-3-k8s-and-cloud-ops/01_keeper_and_chi_cluster.yaml

# 3. Deploy Prometheus ServiceMonitor/alerts and Linux node-tuning DaemonSet
kubectl apply -f module-3-k8s-and-cloud-ops/04_prometheus_and_node_tuning.yaml

# 4. Deploy Grafana with pre-provisioned Prometheus + ClickHouse datasources & dashboards
kubectl apply -f module-3-k8s-and-cloud-ops/05_grafana_observability_stack.yaml
```

> **Local Laptop Resource Tip:** Running 3 Keeper pods + 4 ClickHouse pods + Prometheus + Grafana simultaneously requires ~12–16 GB of RAM. On memory-constrained laptops, reduce the `ClickHouseInstallation` spec in `01_keeper_and_chi_cluster.yaml` to `shardsCount: 1` and `replicasCount: 2` (and `replicas: 1` for Keeper) while keeping the full topology as your production reference.

---

## Course Structure & Module Links

* **[Course Reference Guide (`COURSE_GUIDE.md`)](COURSE_GUIDE.md)** — Complete architectural reference covering MergeTree engine internals, granule scanning mechanics, Kubernetes operations, and ClickHouse Cloud vs. self-hosted trade-offs.

### [Module 1: Storage Internals & Data Skipping Indexes](module-1-indexes/)
* [`skipping_indexes_ddl.sql`](module-1-indexes/skipping_indexes_ddl.sql) — Sparse primary index design, `minmax`, `set`, `bloom_filter`, and `tokenbf_v1` skipping indexes, and `EXPLAIN indexes = 1` granule pruning checks.

### [Module 2: SQL & Write-Path Optimization Labs](module-2-optimizations/)
* [`ex2_1_final_and_distinct.sql`](module-2-optimizations/ex2_1_final_and_distinct.sql) — Removing read-time `FINAL` overhead, replacing exact `count(DISTINCT)` with `uniqCombined`, and aligning `ORDER BY` prefixes.
* [`ex2_2_arrays_and_prewhere.sql`](module-2-optimizations/ex2_2_arrays_and_prewhere.sql) — Eliminating array self-joins with `hasAll()` and moving runtime JSON parsing to insert-time `MATERIALIZED` columns for `PREWHERE` pushdown.
* [`ex2_3_dictionaries.sql`](module-2-optimizations/ex2_3_dictionaries.sql) — Replacing multi-table dimension `JOIN`s with `FLAT` and `HASHED` in-memory ClickHouse Dictionaries (`dictGet`).
* [`ex2_4_window_funnel.sql`](module-2-optimizations/ex2_4_window_funnel.sql) — Replacing multi-step conversion self-joins with single-pass `windowFunnel` aggregations.

### [Module 3: Kubernetes Operations, Reliability & Observability](module-3-k8s-and-cloud-ops/)
* [`00_install_operator.sh`](module-3-k8s-and-cloud-ops/00_install_operator.sh) — Installs the Altinity ClickHouse Operator via Helm or `kubectl`.
* [`01_keeper_and_chi_cluster.yaml`](module-3-k8s-and-cloud-ops/01_keeper_and_chi_cluster.yaml) — Production manifests for a dedicated 3-node ClickHouse Keeper StatefulSet and a 2-shard, 2-replica `ClickHouseInstallation` (CHI).
* [`02_memory_and_spill_config.xml`](module-3-k8s-and-cloud-ops/02_memory_and_spill_config.xml) — Container OOM protection (`max_server_memory_usage_to_ram_ratio`), external `GROUP BY`/`SORT` disk spill thresholds, and `async_insert` settings.
* [`03_distributed_test.sql`](module-3-k8s-and-cloud-ops/03_distributed_test.sql) — Hands-on `ON CLUSTER` DDL for `ReplicatedMergeTree` and `Distributed` tables.
* [`04_prometheus_and_node_tuning.yaml`](module-3-k8s-and-cloud-ops/04_prometheus_and_node_tuning.yaml) — Prometheus `:9363` exporter setup, `ServiceMonitor` alert rules (parts count, replication delay, Keeper health), and a Linux worker node `DaemonSet` (`THP=madvise`, `kernel.task_delayacct=1`).
* [`05_grafana_observability_stack.yaml`](module-3-k8s-and-cloud-ops/05_grafana_observability_stack.yaml) — Grafana deployment with pre-provisioned Prometheus and ClickHouse native datasources plus a cluster health and p99 query latency dashboard.

### [Module 4: End-to-End Capstone Pipeline](module-4-capstone/)
* [`01_schema_and_mv.sql`](module-4-capstone/01_schema_and_mv.sql) — High-throughput FinTech authorization pipeline combining `MergeTree` + `TTL`, `ReplacingMergeTree(updated_at)` for out-of-order state, and an `AggregatingMergeTree` + `MATERIALIZED VIEW` rollup.
* [`02_synthetic_load.sql`](module-4-capstone/02_synthetic_load.sql) — Generates 5 million synthetic events via `numbers()` and simulates out-of-order updates.
* [`03_dashboard_and_explain.sql`](module-4-capstone/03_dashboard_and_explain.sql) — Queries latest state via `argMax` without `FINAL`, reads pre-aggregated `-Merge` states, and verifies granule pruning with `EXPLAIN indexes = 1`.

### [Module 5: Production Debugging Lab](module-5-production-debugging-lab/)
* [`01_broken_workload.sql`](module-5-production-debugging-lab/01_broken_workload.sql) — Anti-pattern schema and slow analytical queries exhibiting over-partitioning, `FINAL` scans, and unindexed JSON filters.
* [`02_refactored_solution.sql`](module-5-production-debugging-lab/02_refactored_solution.sql) — Annotated fixes demonstrating schema redesign, dictionary lookups, and materialized rollups.

### [Module 6: Production Diagnostic Toolkit](module-6-diagnostic-toolkit/)
* [`health_checks.sql`](module-6-diagnostic-toolkit/health_checks.sql) — Ready-to-run `system.*` queries for inspecting active parts per partition, running merges, replica lag, stuck mutations, silent Materialized View errors (`system.query_views_log`), shard data skew, and top query patterns by `normalized_query_hash`.

### [Module 7: Production Architecture & Escalation Scenarios](module-7-architecture-scenarios/)
* [`ARCHITECTURE_SCENARIOS.md`](module-7-architecture-scenarios/ARCHITECTURE_SCENARIOS.md) — Six real-world production engineering and L3 escalation scenarios covering colocated shard joins, GDPR lightweight deletes vs. crypto-shredding, zero-downtime Materialized View schema evolution, Keeper quorum recovery, log migration from Elasticsearch, and high-QPS point lookups.

### [Module 8: Capacity Planning, Migrations & Operations Playbook](module-8-operations-playbook/)
* [`01_sizing_and_capacity_guide.md`](module-8-operations-playbook/01_sizing_and_capacity_guide.md) — Storage, vCPU, RAM, and Keeper sizing formulas, copy-on-write merge headroom rules (25–30%), and NVMe + S3 tiered storage math.
* [`02_migration_and_cutover_checklist.sql`](module-8-operations-playbook/02_migration_and_cutover_checklist.sql) — Zero-downtime dual-write strategy, throttled S3 historical backfills, and aggregate parity validation queries.
* [`03_client_handover_template.md`](module-8-operations-playbook/03_client_handover_template.md) — Standardized documentation template for architecture trade-offs, sizing assumptions, and Day-2 operational runbooks.

---

## Recommended Workflow & Cleanup

* **Inspect query execution metrics:** Always test queries inside `clickhouse-client` rather than generic GUI wrappers so you can verify `Elapsed`, `Processed rows`, and `Peak memory` output directly.
* **Clean up local environments when finished:**
  ```bash
  # Stop and remove Phase 1 Docker container
  docker rm -f clickhouse-lab

  # Remove Phase 2 Kubernetes resources
  kubectl delete -f module-3-k8s-and-cloud-ops/05_grafana_observability_stack.yaml --ignore-not-found
  kubectl delete -f module-3-k8s-and-cloud-ops/04_prometheus_and_node_tuning.yaml --ignore-not-found
  kubectl delete -f module-3-k8s-and-cloud-ops/01_keeper_and_chi_cluster.yaml --ignore-not-found
  ```
