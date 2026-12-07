-- Replace chained dimension JOINs with O(1) in-memory ClickHouse Dictionaries
CREATE DICTIONARY IF NOT EXISTS dict_campaigns (
    campaign_id UInt64,
    advertiser_id UInt64,
    campaign_type String
)
PRIMARY KEY campaign_id
SOURCE(CLICKHOUSE(TABLE 'campaigns'))
LIFETIME(MIN 300 MAX 600)
LAYOUT(FLAT());

CREATE DICTIONARY IF NOT EXISTS dict_advertisers (
    advertiser_id UInt64,
    industry String
)
PRIMARY KEY advertiser_id
SOURCE(CLICKHOUSE(TABLE 'advertisers'))
LIFETIME(MIN 300 MAX 600)
LAYOUT(HASHED());

SELECT
    dictGet('dict_advertisers', 'industry', dictGet('dict_campaigns', 'advertiser_id', campaign_id)) AS industry,
    dictGet('dict_campaigns', 'campaign_type', campaign_id) AS campaign_type,
    sum(cost_micros) / 1e6 AS spend
FROM ad_impressions
WHERE impression_date >= today() - 7
GROUP BY industry, campaign_type;
