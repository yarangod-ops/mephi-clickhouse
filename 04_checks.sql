USE ad_analytics;

SELECT throwIf((SELECT count() FROM next_channels)<4,'channel volume'),
       throwIf((SELECT count() FROM next_campaigns)<4,'campaign volume'),
       throwIf((SELECT count() FROM next_events)<10000,'event volume'),
       throwIf((SELECT uniqExact(event_type) FROM next_events)<>3,'event types'),
       throwIf((SELECT uniqExact(device) FROM next_events)<2,'devices'),
       throwIf((SELECT uniqExact(country) FROM next_events)<2,'countries'),
       throwIf((SELECT uniqExact(target_audience) FROM next_campaigns)<2,'audiences');

SELECT throwIf(count()<>uniqExact(event_id)
               OR countIf(event_date<>toDate(event_ts,'UTC') OR cost<0 OR revenue<0
                          OR (event_type<>'conversion' AND revenue<>0))>0,'raw event keys/values')
FROM next_events;

SELECT throwIf(count()>0,'bad foreign reference or invalid campaign date')
FROM next_events e
LEFT JOIN next_campaigns c ON e.campaign_id=c.campaign_id AND e.channel_id=c.channel_id
LEFT JOIN next_channels h ON e.channel_id=h.channel_id
WHERE c.campaign_id=0 OR h.channel_id=0 OR e.event_date NOT BETWEEN c.start_date AND c.end_date;

SELECT throwIf(count()>0,'invalid journey cardinality, ownership or chronology')
FROM (
    SELECT journey_id
    FROM next_events GROUP BY journey_id
    HAVING countIf(event_type='impression')<>1
        OR countIf(event_type='click')>1 OR countIf(event_type='conversion')>countIf(event_type='click')
        OR uniqExact((campaign_id,channel_id,event_date,country,device))<>1
        OR (countIf(event_type='click')>0
            AND minIf(event_ts,event_type='click')<=minIf(event_ts,event_type='impression'))
        OR (countIf(event_type='conversion')>0
            AND minIf(event_ts,event_type='conversion')<=minIf(event_ts,event_type='click'))
);

-- Сверяем показатели витрины с исходными событиями по каждой кампании, дате и каналу.
SELECT throwIf(count()>0,'missing, duplicated or unreconciled mart key')
FROM (
    SELECT campaign_id,event_date,channel_id
    FROM (
        SELECT campaign_id,event_date,channel_id,
               toInt64(event_type='impression') AS i,toInt64(event_type='click') AS c,
               toInt64(event_type='conversion') AS v,
               toDecimal128(cost,2) AS s,toDecimal128(revenue,2) AS r,0 AS mart
        FROM next_events
        UNION ALL
        SELECT campaign_id,event_date,channel_id,-toInt64(impressions),-toInt64(clicks),
               -toInt64(conversions),-toDecimal128(spend,2),-toDecimal128(revenue,2),1
        FROM next_kpi
    )
    GROUP BY campaign_id,event_date,channel_id
    HAVING sum(i)<>0 OR sum(c)<>0 OR sum(v)<>0 OR sum(s)<>0 OR sum(r)<>0 OR sum(mart)<>1
);

SELECT throwIf(countIf(ctr IS NULL OR abs(ctr*impressions-clicks)>1e-8)>0,'CTR'),
       throwIf(countIf((clicks=0)<>(cvr IS NULL) OR abs(cvr*clicks-conversions)>1e-8)>0,'CVR'),
       throwIf(countIf((conversions=0)<>(cpa IS NULL) OR abs(cpa*conversions-toFloat64(spend))>1e-8)>0,'CPA'),
       throwIf(countIf((spend=0)<>(roi IS NULL)
                 OR abs((roi+1)*toFloat64(spend)-toFloat64(revenue))>1e-8)>0,'ROI'),
       throwIf(countIf(clicks=0)=0 OR countIf(conversions=0)=0 OR countIf(spend=0)=0,'zero test coverage')
FROM next_kpi;

SELECT 'PASS: source volume, journeys, dimensional links, full-grain totals and KPI' AS checks,
       count() AS kpi_rows,sum(impressions) AS impressions,sum(clicks) AS clicks,
       sum(conversions) AS conversions,sum(spend) AS spend,sum(revenue) AS revenue
FROM next_kpi;
