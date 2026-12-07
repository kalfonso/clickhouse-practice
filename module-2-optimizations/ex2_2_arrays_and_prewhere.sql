-- Materialize JSON fields at insert time and use bloom_filter on Array(String)
ALTER TABLE traces
    ADD COLUMN IF NOT EXISTS error_code LowCardinality(String) MATERIALIZED JSONExtractString(raw_payload, 'error_code'),
    ADD INDEX IF NOT EXISTS idx_tags tags TYPE bloom_filter(0.01) GRANULARITY 2;

SELECT
    trace_id,
    error_code
FROM traces
WHERE hasAll(tags, ['env:prod', 'service:checkout'])
  AND error_code != '';
