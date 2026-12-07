CREATE DATABASE IF NOT EXISTS prod_lab;

CREATE TABLE prod_lab.events (
    tenant_id LowCardinality(String),
    event_time DateTime64(3) CODEC(Delta, ZSTD(1)),
    status_code UInt16,
    trace_id UUID,
    log_message String,
    INDEX idx_status status_code TYPE set(100) GRANULARITY 4,
    INDEX idx_trace trace_id TYPE bloom_filter(0.01) GRANULARITY 2,
    INDEX idx_log_tokens log_message TYPE tokenbf_v1(32768, 3, 0) GRANULARITY 4
)
ENGINE = MergeTree()
PARTITION BY toYYYYMM(event_time)
ORDER BY (tenant_id, event_time);

INSERT INTO prod_lab.events
SELECT
    concat('tenant_', toString(number % 20)) AS tenant_id,
    now() - INTERVAL (number % 86400) SECOND AS event_time,
    if(number % 50 = 0, 500, 200) AS status_code,
    generateUUIDv4() AS trace_id,
    if(number % 50 = 0, 'ERROR Upstream timeout in payment gateway', 'INFO Request completed') AS log_message
FROM numbers(1000000);

-- Verify primary key granule pruning
EXPLAIN indexes = 1
SELECT count()
FROM prod_lab.events
WHERE tenant_id = 'tenant_5'
  AND event_time >= now() - INTERVAL 1 HOUR;

-- Verify secondary skipping index pruning
EXPLAIN indexes = 1
SELECT count()
FROM prod_lab.events
WHERE status_code = 500
  AND hasToken(log_message, 'ERROR');
