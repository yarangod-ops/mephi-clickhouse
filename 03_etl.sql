USE ad_analytics;
CREATE TABLE IF NOT EXISTS next_kpi AS campaign_kpi;
TRUNCATE TABLE next_kpi;

INSERT INTO next_kpi
WITH daily AS (
    SELECT campaign_id,event_date,channel_id,
           countIf(event_type='impression') AS impressions,
           countIf(event_type='click') AS clicks,
           countIf(event_type='conversion') AS conversions,
           sum(cost) AS spend,sum(revenue) AS revenue
    FROM next_events GROUP BY campaign_id,event_date,channel_id
)
SELECT *, clicks / nullIf(impressions,0), conversions / nullIf(clicks,0),
       toFloat64(spend) / nullIf(conversions,0),
       (toFloat64(revenue)-toFloat64(spend)) / nullIf(toFloat64(spend),0)
FROM daily;
