CREATE DATABASE IF NOT EXISTS dist_lab ON CLUSTER 'main';

CREATE TABLE IF NOT EXISTS dist_lab.events_local ON CLUSTER 'main' (
    tenant_id LowCardinality(String),
    event_id UUID,
    event_time DateTime64(3) CODEC(Delta, ZSTD(1)),
    amount UInt64
)
ENGINE = ReplicatedMergeTree('/clickhouse/tables/{shard}/dist_lab/events_local', '{replica}')
PARTITION BY toYYYYMM(event_time)
ORDER BY (tenant_id, event_time);

CREATE TABLE IF NOT EXISTS dist_lab.events_all ON CLUSTER 'main'
AS dist_lab.events_local
ENGINE = Distributed('main', 'dist_lab', 'events_local', cityHash64(tenant_id, event_id));

INSERT INTO dist_lab.events_all
SELECT
    concat('tenant_', toString(number % 50)),
    generateUUIDv4(),
    now() - INTERVAL (number % 3600) SECOND,
    number % 1000
FROM numbers(500000);

SELECT hostName() AS node, count() AS rows
FROM clusterAllReplicas('main', dist_lab.events_local)
GROUP BY node
ORDER BY node;
