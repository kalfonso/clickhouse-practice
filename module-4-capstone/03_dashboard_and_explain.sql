-- 1. Latest risk score lookup without FINAL
SELECT
    merchant_id,
    argMax(risk_score, updated_at) AS latest_risk_score,
    max(updated_at) AS last_updated
FROM fintech.merchant_risk
WHERE merchant_id = 'merch_42'
GROUP BY merchant_id;

-- 2. Sub-millisecond dashboard rollup query
SELECT
    minute,
    countMerge(total_tx) AS total_count,
    round((countIfMerge(declined_tx) / total_count) * 100, 2) AS decline_rate_pct,
    quantilesMerge(0.99)(latency_p99)[1] AS p99_latency_ms
FROM fintech.merchant_metrics_1m
WHERE merchant_id = 'merch_42'
  AND minute >= now() - INTERVAL 6 HOUR
GROUP BY minute
ORDER BY minute DESC;

-- 3. Primary index granule pruning verification
EXPLAIN indexes = 1
SELECT count()
FROM fintech.payments_raw
WHERE merchant_id = 'merch_42'
  AND status = 'DECLINED'
  AND event_time >= now() - INTERVAL 1 HOUR;
