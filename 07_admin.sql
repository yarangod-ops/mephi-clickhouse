USE ad_analytics;

SELECT table,partition,count() AS active_parts,sum(rows) AS rows,sum(bytes_on_disk) AS bytes
FROM system.parts WHERE database='ad_analytics' AND active
  AND table IN ('raw_ads_events','campaign_kpi')
GROUP BY table,partition ORDER BY table,partition;

SELECT count() AS currently_merging
FROM system.merges WHERE database='ad_analytics';

EXPLAIN indexes=1
SELECT sum(spend) FROM campaign_kpi WHERE campaign_id={campaign:UInt32} AND event_date BETWEEN
    subtractDays({as_of:Date},6) AND {as_of:Date};

SET log_comment='mephi_comparison_raw';
SELECT sum(cost) AS spend,sum(revenue) AS revenue
FROM raw_ads_events WHERE campaign_id={campaign:UInt32} AND event_date BETWEEN
    subtractDays({as_of:Date},6) AND {as_of:Date};
SET log_comment='mephi_comparison_kpi';
SELECT sum(spend) AS spend,sum(revenue) AS revenue
FROM campaign_kpi WHERE campaign_id={campaign:UInt32} AND event_date BETWEEN
    subtractDays({as_of:Date},6) AND {as_of:Date};
SET log_comment='';

SYSTEM FLUSH LOGS;
SELECT log_comment,query_duration_ms,read_rows,read_bytes
FROM system.query_log WHERE type='QueryFinish' AND current_database='ad_analytics'
  AND log_comment IN ('mephi_comparison_raw','mephi_comparison_kpi')
  AND query LIKE 'SELECT sum(%'
ORDER BY event_time_microseconds DESC LIMIT 1 BY log_comment;
