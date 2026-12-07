-- ANTI-PATTERN SCHEMA & QUERY FOR DEBUGGING PRACTICE
-- Issues embedded:
-- 1. Over-granular partition key (toStartOfHour -> creates thousands of partitions and Too Many Parts)
-- 2. ORDER BY starts with high-cardinality UUID instead of low-cardinality tenant_id
-- 3. Unbounded String types instead of LowCardinality(String)
-- 4. Query uses FINAL + count(DISTINCT) + unindexed JSONExtractString in WHERE

CREATE TABLE broken_orders (
    order_id UUID,
    tenant_id String,
    region String,
    metadata_json String,
    amount Float64,
    updated_at DateTime
)
ENGINE = ReplacingMergeTree(updated_at)
PARTITION BY toStartOfHour(updated_at)
ORDER BY (order_id, updated_at);

SELECT
    region,
    count(DISTINCT tenant_id) AS unique_tenants,
    sum(amount) AS revenue
FROM broken_orders FINAL
WHERE JSONExtractString(metadata_json, 'channel') = 'mobile'
  AND updated_at >= now() - INTERVAL 7 DAY
GROUP BY region;
