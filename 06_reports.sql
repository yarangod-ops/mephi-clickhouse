USE ad_analytics;

SELECT '1 — ROI за 7 дней';
SELECT k.campaign_id,any(c.campaign_name) AS campaign,sum(k.spend) AS spend_7d,
       sum(k.revenue) AS revenue_7d,
       round((toFloat64(revenue_7d)-toFloat64(spend_7d))/nullIf(toFloat64(spend_7d),0),3) AS roi_7d
FROM campaign_kpi k INNER JOIN campaigns c USING(campaign_id)
WHERE k.event_date BETWEEN subtractDays({as_of:Date},6) AND {as_of:Date}
GROUP BY k.campaign_id HAVING spend_7d>0 ORDER BY roi_7d DESC,k.campaign_id LIMIT 5;

SELECT '2 — каналы по CPA';
SELECT k.channel_id,any(c.channel_name) AS channel,any(c.channel_type) AS type,sum(k.conversions) AS conversions_total,
       sum(k.spend) AS spend_total,round(toFloat64(spend_total)/nullIf(conversions_total,0),2) AS channel_cpa
FROM campaign_kpi k INNER JOIN channels c USING(channel_id)
GROUP BY k.channel_id HAVING conversions_total>0
ORDER BY channel_cpa,k.channel_id LIMIT 5;

SELECT '3 — кампании с CTR ниже 1%';
SELECT k.campaign_id,any(c.campaign_name) AS campaign,sum(k.impressions) AS impressions_total,
       sum(k.clicks) AS clicks_total,round(100*clicks_total/nullIf(impressions_total,0),3) AS ctr_percent
FROM campaign_kpi k INNER JOIN campaigns c USING(campaign_id)
GROUP BY k.campaign_id
HAVING clicks_total/nullIf(impressions_total,0)<0.01 ORDER BY ctr_percent,k.campaign_id;

SELECT '4 — дневная динамика кампании';
SELECT event_date,spend,revenue,revenue-spend AS contribution,conversions
FROM campaign_kpi WHERE campaign_id={campaign:UInt32} ORDER BY event_date;

SELECT '5 — фактический расход и дневной бюджет';
WITH subtractDays(today(),364) AS first_day,
     budget_days AS (
         SELECT c.campaign_id,c.campaign_name,c.daily_budget,d.event_date
         FROM campaigns c
         CROSS JOIN (
             SELECT addDays(first_day,number) AS event_date FROM numbers(365)
         ) d
         WHERE d.event_date BETWEEN c.start_date AND least(c.end_date,{as_of:Date})
     ),
     spend_by_day AS (
         SELECT campaign_id,event_date,sum(spend) AS actual_spend
         FROM campaign_kpi
         WHERE event_date BETWEEN first_day AND {as_of:Date}
         GROUP BY campaign_id,event_date
     )
SELECT d.event_date,d.campaign_id,d.campaign_name,
       ifNull(s.actual_spend,toDecimal128(0,2)) AS spend,d.daily_budget,
       spend-d.daily_budget AS over_budget_by,
       round(100*toFloat64(spend)/nullIf(toFloat64(d.daily_budget),0),2) AS spent_percent
FROM budget_days d LEFT JOIN spend_by_day s
  ON d.campaign_id=s.campaign_id AND d.event_date=s.event_date
ORDER BY over_budget_by DESC,d.event_date,d.campaign_id;
