INSERT INTO fintech.payments_raw
SELECT
    generateUUIDv4() AS payment_id,
    concat('merch_', toString(number % 500)) AS merchant_id,
    if(number % 20 = 0, 'DECLINED', 'APPROVED') AS status,
    400000 + (number % 99999) AS card_bin,
    100 + (number % 50000) AS amount_cents,
    15 + (number % 450) AS latency_ms,
    now() - INTERVAL (number % 21600) SECOND AS event_time
FROM numbers(5000000);

INSERT INTO fintech.merchant_risk VALUES
    ('merch_42', 0.85, '2026-12-06 12:05:00.000'),
    ('merch_42', 0.20, '2026-12-06 12:01:00.000');
