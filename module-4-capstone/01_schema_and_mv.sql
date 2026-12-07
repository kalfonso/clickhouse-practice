CREATE DATABASE IF NOT EXISTS fintech;

CREATE TABLE IF NOT EXISTS fintech.payments_raw (
    payment_id UUID,
    merchant_id LowCardinality(String),
    status LowCardinality(String),
    card_bin UInt32,
    amount_cents UInt64,
    latency_ms UInt32 CODEC(T64, ZSTD(1)),
    event_time DateTime64(3) CODEC(Delta, ZSTD(1)),
    INDEX idx_bin card_bin TYPE bloom_filter(0.01) GRANULARITY 4
)
ENGINE = MergeTree()
PARTITION BY toYYYYMMDD(event_time)
ORDER BY (merchant_id, status, event_time)
TTL toDateTime(event_time) + INTERVAL 30 DAY;

CREATE TABLE IF NOT EXISTS fintech.merchant_risk (
    merchant_id LowCardinality(String),
    risk_score Float32,
    updated_at DateTime64(3)
)
ENGINE = ReplacingMergeTree(updated_at)
ORDER BY merchant_id;

CREATE TABLE IF NOT EXISTS fintech.merchant_metrics_1m (
    merchant_id LowCardinality(String),
    minute DateTime,
    total_tx AggregateFunction(count),
    declined_tx AggregateFunction(countIf, UInt8),
    latency_p99 AggregateFunction(quantiles(0.99), UInt32)
)
ENGINE = AggregatingMergeTree()
PARTITION BY toYYYYMM(minute)
ORDER BY (merchant_id, minute);

CREATE MATERIALIZED VIEW IF NOT EXISTS fintech.merchant_metrics_1m_mv
TO fintech.merchant_metrics_1m AS
SELECT
    merchant_id,
    toStartOfMinute(event_time) AS minute,
    countState() AS total_tx,
    countIfState(status = 'DECLINED') AS declined_tx,
    quantilesState(0.99)(latency_ms) AS latency_p99
FROM fintech.payments_raw
GROUP BY merchant_id, minute;
