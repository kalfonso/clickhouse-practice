# Production Engineering & Escalation Scenarios

## Scenario 1: Colocated Distributed Joins Without OOM
* **Problem:** Joining two multi-billion-row `Distributed` tables across a 4-shard cluster causes network shuffling and `MEMORY_LIMIT_EXCEEDED`.
* **Solution:** Shard both local tables using the exact same `sharding_key` (e.g., `cityHash64(tenant_id)`), then execute `GLOBAL` or local colocated joins (`distributed_product_mode = 'local'`) so each shard joins its local subset independently without cross-shard data transfer.

## Scenario 2: High-Frequency GDPR / User Data Erasure
* **Problem:** Running `ALTER TABLE ... DELETE WHERE user_id = X` per request triggers expensive part rewrites and merge starvation.
* **Solution:** Batch deletes into scheduled daily windows, use Lightweight Deletes (`DELETE FROM table WHERE ...` which writes lightweight masks instead of rewriting columns immediately), or use per-user encryption keys stored in an external KMS/Dictionary so deleting the user's key renders historical rows cryptographically unrecoverable.

## Scenario 3: Zero-Downtime Materialized View Schema Evolution
* **Problem:** Adding a new metric column to an active `AggregatingMergeTree` table fed by a high-throughput `MATERIALIZED VIEW`.
* **Solution:**
  1. `ALTER TABLE target_agg ADD COLUMN new_metric AggregateFunction(...)`
  2. `ALTER TABLE source_raw ADD COLUMN ...` (if needed)
  3. Update the view atomically using `CREATE OR REPLACE VIEW target_mv TO target_agg AS SELECT ...` (supported natively in modern ClickHouse without dropping queued inserts).

## Scenario 4: Recovering Lost Keeper Quorum in Kubernetes
* **Problem:** Two of three ClickHouse Keeper pods lose their PVCs simultaneously, breaking Raft quorum and switching all ClickHouse replicas to read-only.
* **Solution:**
  1. Restore the 3-node Keeper StatefulSet with clean storage so a fresh Raft quorum starts.
  2. On each ClickHouse node, run `SYSTEM RESTORE REPLICA db.table` for affected `ReplicatedMergeTree` tables—ClickHouse rebuilds Keeper metadata directly from the surviving local disk parts without data loss.

## Scenario 5: Migrating High-Volume Logs from Elasticsearch to ClickHouse
* **Problem:** Reducing storage and compute costs by 70%+ while preserving sub-second log search.
* **Solution:** Replace dynamic inverted indexes with a wide `MergeTree` schema: extract high-frequency fields (`service`, `level`, `trace_id`) into `LowCardinality(String)` / `UUID` columns in `ORDER BY`, apply `ZSTD(1)` + `tokenbf_v1` skipping indexes on raw message bodies, and use `JSON` / `Map(String, String)` for dynamic attributes.

## Scenario 6: High-QPS Point Lookups on ClickHouse
* **Problem:** Serving 5,000 QPS point lookups (`WHERE event_id = '...'`) on a multi-terabyte table.
* **Solution:** Place `event_id` in `ORDER BY`, lower `index_granularity` from `8192` to `1024` or `2048` to reduce read amplification per lookup, add a `bloom_filter` skipping index if `event_id` is secondary, and enable uncompressed/mark caches (`mark_cache_size`, `uncompressed_cache_size`).
