-- PRODUCTION REFACTORED SCHEMA & QUERY
CREATE TABLE orders_optimized (
    order_id UUID,
    tenant_id LowCardinality(String),
    region LowCardinality(String),
    channel LowCardinality(String) MATERIALIZED JSONExtractString(metadata_json, 'channel'),
    metadata_json String,
    amount Decimal(18, 2),
    updated_at DateTime CODEC(Delta, ZSTD(1))
)
ENGINE = ReplacingMergeTree(updated_at)
PARTITION BY toYYYYMM(updated_at)
ORDER BY (channel, region, updated_at, order_id);

-- Deduplicate per order_id using argMax before aggregating revenue and unique tenants
SELECT
    region,
    uniqCombined(tenant_id) AS unique_tenants,
    sum(latest_amount) AS revenue
FROM (
    SELECT
        order_id,
        any(region) AS region,
        any(tenant_id) AS tenant_id,
        argMax(amount, updated_at) AS latest_amount
    FROM orders_optimized
    WHERE channel = 'mobile'
      AND updated_at >= now() - INTERVAL 7 DAY
    GROUP BY order_id
)
GROUP BY region;
