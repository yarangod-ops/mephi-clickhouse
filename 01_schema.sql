CREATE DATABASE IF NOT EXISTS ad_analytics ENGINE = Atomic;
USE ad_analytics;
SELECT version() AS server_version, {as_of:Date} AS report_date;
SELECT throwIf({as_of:Date} > today() OR {as_of:Date} < subtractDays(today(), 318),
               'as_of must be in the retained interval and cannot be in the future');

CREATE TABLE IF NOT EXISTS channels (
    channel_id UInt16,
    channel_name String,
    channel_type LowCardinality(String)
) ENGINE=MergeTree ORDER BY channel_id;

CREATE TABLE IF NOT EXISTS campaigns (
    campaign_id UInt32,
    campaign_name String,
    channel_id UInt16,
    start_date Date,
    end_date Date,
    daily_budget Decimal(12,2),
    target_audience LowCardinality(String)
) ENGINE=MergeTree ORDER BY campaign_id;

CREATE TABLE IF NOT EXISTS raw_ads_events (
    event_id UInt64,
    event_date Date,
    campaign_id UInt32,
    channel_id UInt16,
    event_type Enum8('impression'=1,'click'=2,'conversion'=3),
    cost Decimal(12,2),
    revenue Decimal(12,2),
    device LowCardinality(String),
    country LowCardinality(String),
    journey_id UInt64,
    event_ts DateTime('UTC')
) ENGINE=MergeTree
PARTITION BY toYYYYMM(event_date)
ORDER BY (campaign_id,event_date,channel_id,event_type,journey_id)
TTL event_date + INTERVAL 365 DAY DELETE
SETTINGS index_granularity=1024;

CREATE TABLE IF NOT EXISTS campaign_kpi (
    campaign_id UInt32,
    event_date Date,
    channel_id UInt16,
    impressions UInt64,
    clicks UInt64,
    conversions UInt64,
    spend Decimal(20,2),
    revenue Decimal(20,2),
    ctr Nullable(Float64),
    cvr Nullable(Float64),
    cpa Nullable(Float64),
    roi Nullable(Float64)
) ENGINE=MergeTree
PARTITION BY toYYYYMM(event_date)
ORDER BY (campaign_id,event_date,channel_id)
TTL event_date + INTERVAL 365 DAY DELETE
SETTINGS index_granularity=128;
