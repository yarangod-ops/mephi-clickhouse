USE ad_analytics;
EXCHANGE TABLES channels AND next_channels;
EXCHANGE TABLES campaigns AND next_campaigns;
EXCHANGE TABLES raw_ads_events AND next_events;
EXCHANGE TABLES campaign_kpi AND next_kpi;
DROP TABLE next_channels SYNC;
DROP TABLE next_campaigns SYNC;
DROP TABLE next_events SYNC;
DROP TABLE next_kpi SYNC;
