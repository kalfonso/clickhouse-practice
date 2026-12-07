-- Single-pass conversion funnel without self-joins
SELECT
    level,
    count() AS users_reached
FROM (
    SELECT
        user_id,
        windowFunnel(3600)(
            event_time,
            event_type = 'PageView',
            event_type = 'AddToCart',
            event_type = 'Purchase'
        ) AS level
    FROM events
    WHERE event_time >= '2026-12-05 00:00:00'
      AND event_time <  '2026-12-06 00:00:00'
      AND event_type IN ('PageView', 'AddToCart', 'Purchase')
    GROUP BY user_id
)
WHERE level > 0
GROUP BY level
ORDER BY level;
