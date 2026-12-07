-- Optimized pattern: avoid FINAL and exact count(DISTINCT) for unique user counts
-- Schema ORDER BY should lead with low-cardinality filter 'country', then time:
-- ORDER BY (country, toStartOfHour(event_time), user_id, event_id)

SELECT
    toStartOfHour(event_time) AS hr,
    uniqCombined(user_id) AS active_users
FROM user_activity
WHERE country = 'AU'
  AND event_time >= now() - INTERVAL 24 HOUR
GROUP BY hr
ORDER BY hr;
