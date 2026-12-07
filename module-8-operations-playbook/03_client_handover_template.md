# Production Architecture & Day-2 Operations Runbook

## 1. System Overview & Sizing Summary
* **Topology:** `<N>` Shards × `<M>` Replicas (`ReplicatedMergeTree`) + 3-Node ClickHouse Keeper Quorum.
* **Peak Ingest Capacity:** `<X>` rows/sec (`<Y>` MB/s raw).
* **Retention Policy:** Hot SSD (`<D1>` days) -> Cold Object Storage (`<D2>` days) via table `TTL`.

## 2. Schema Design & Trade-Offs
* **Primary Key (`ORDER BY`):** `(<col1>, <col2>, <timestamp>)` — optimized for filtering by `<col1>` and time-range scans. Queries filtering solely on unindexed columns require full scans or secondary skipping indexes.
* **Partitioning (`PARTITION BY`):** `toYYYYMM(<timestamp>)` — keeps active partition count low (< 100) for fast `DROP PARTITION` TTL expiration and healthy merge throughput.

## 3. Day-2 Operational Alerts & Runbooks
* **Alert 1 — Parts per Partition > 300:** Verify upstream batching (10k–100k rows/insert) and confirm `async_insert = 1` is active.
* **Alert 2 — Replica Absolute Delay > 120s:** Inspect `system.replication_queue` for network or disk I/O bottlenecks; check Keeper Raft leader health.
* **Alert 3 — Server RAM > 80% Limit:** Identify top memory consumers in `system.query_log` by `normalized_query_hash` and verify external disk spill settings (`max_bytes_before_external_group_by`).
