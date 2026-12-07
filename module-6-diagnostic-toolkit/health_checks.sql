-- 1. Active system configuration warnings
SELECT * FROM system.warnings;

-- 2. Top partitions approaching part-count throttling (alert > 300)
SELECT
    database,
    table,
    partition,
    count() AS active_parts,
    sum(rows) AS total_rows,
    formatReadableSize(sum(bytes_on_disk)) AS disk_size
FROM system.parts
WHERE active
GROUP BY database, table, partition
ORDER BY active_parts DESC
LIMIT 20;

-- 3. Currently running background merges
SELECT
    database,
    table,
    round(elapsed, 1) AS elapsed_sec,
    round(progress * 100, 1) AS pct_done,
    num_parts,
    formatReadableSize(total_size_bytes_compressed) AS size,
    formatReadableSize(memory_usage) AS ram_used
FROM system.merges
ORDER BY elapsed DESC;

-- 4. Replica health, read-only status, and lag
SELECT
    database,
    table,
    is_leader,
    is_readonly,
    absolute_delay,
    queue_size,
    last_queue_update_exception
FROM system.replicas
WHERE is_readonly = 1 OR absolute_delay > 30 OR queue_size > 20;

-- 5. Stuck mutations (ALTER TABLE UPDATE / DELETE)
SELECT
    database,
    table,
    mutation_id,
    command,
    create_time,
    parts_to_do,
    latest_fail_reason
FROM system.mutations
WHERE is_done = 0;

-- 6. Silent Materialized View failures
SELECT
    view_name,
    status,
    count() AS failures,
    any(exception) AS sample_exception
FROM system.query_views_log
WHERE status != 'QueryFinish'
  AND event_time >= now() - INTERVAL 24 HOUR
GROUP BY view_name, status
ORDER BY failures DESC;

-- 7. Query pattern profiling via normalized_query_hash
SELECT
    normalized_query_hash,
    count() AS executions,
    round(sum(query_duration_ms) / 1000, 2) AS total_sec,
    round(quantile(0.99)(query_duration_ms), 1) AS p99_ms,
    formatReadableSize(max(memory_usage)) AS peak_ram,
    sum(read_rows) AS total_rows_read,
    any(query) AS sample_query
FROM system.query_log
WHERE type = 'QueryFinish'
  AND event_time >= now() - INTERVAL 24 HOUR
GROUP BY normalized_query_hash
ORDER BY total_sec DESC
LIMIT 15;
