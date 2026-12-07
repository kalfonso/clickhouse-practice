-- ZERO-DOWNTIME MIGRATION & CUTOVER PLAYBOOK

-- Step 1: Enable dual-write from ingestion pipeline (Kafka/Vector) into ClickHouse from T0.

-- Step 2: Backfill historical data in controlled partition chunks (avoiding Too Many Parts)
SET max_insert_threads = 4;
SET min_insert_block_size_rows = 100000;
SET min_insert_block_size_bytes = 268435456;

INSERT INTO prod.events_target
SELECT *
FROM s3(
    'https://my-bucket.s3.ap-southeast-2.amazonaws.com/archive/2026-11/*.parquet',
    'Parquet'
);

-- Step 3: Monitor background merges between backfill batches until parts stabilize
SELECT count() AS active_parts
FROM system.parts
WHERE active AND database = 'prod' AND table = 'events_target';

-- Step 4: Parity validation query (compare counts, sums, and time bounds against legacy store)
SELECT
    toYYYYMMDD(event_time) AS day,
    count() AS total_rows,
    sum(amount_cents) AS total_amount,
    uniqExact(user_id) AS unique_users,
    min(event_time) AS min_ts,
    max(event_time) AS max_ts
FROM prod.events_target
WHERE event_time >= '2026-11-01 00:00:00'
  AND event_time <  '2026-12-01 00:00:00'
GROUP BY day
ORDER BY day;
