USE ad_analytics;
-- The SQL is a complete simulation for one date, with exclusive ownership of these tables.
CREATE TABLE IF NOT EXISTS next_channels AS channels;
CREATE TABLE IF NOT EXISTS next_campaigns AS campaigns;
CREATE TABLE IF NOT EXISTS next_events AS raw_ads_events;
TRUNCATE TABLE next_channels;
TRUNCATE TABLE next_campaigns;
TRUNCATE TABLE next_events;

INSERT INTO next_channels VALUES (1,'Поиск','cpc'),(2,'Видео','cpm'),(3,'Партнёрские обзоры','affiliate'), (4,'Рассылка','owned'),(5,'Медийная сеть','display');

INSERT INTO next_campaigns
WITH {as_of:Date} AS anchor
SELECT number+1,
       arrayElement(['Ночной город','Широкий охват','Музеи рядом','Выходные с детьми',
                     'Вечерние экскурсии','Книжный клуб','Сезонная подписка','Архив кино'],number+1),
       1 + number % 5,
       subtractDays(anchor,46 - 2*toInt32(number)),
       subtractDays(anchor,if(number=7,12,0)),
       arrayElement([30,15,12,0,45,20,19,18],number+1),
       arrayElement(['туристы','широкая','местные','семьи','туристы','местные','семьи','местные'],number+1)
FROM numbers(8);

INSERT INTO next_events
WITH {as_of:Date} AS anchor,
journeys AS (
    SELECT n.number AS journey,
           addDays(subtractDays(anchor,46),intDiv(n.number,8*140)) AS day,
           c.campaign_id AS campaign, c.channel_id AS channel,
           800 + cityHash64(n.number,'time') % 80000 AS second,
           cityHash64(n.number,'click') AS click_draw,
           cityHash64(n.number,'conversion') AS conversion_draw,
           cityHash64(n.number,'context') AS context_draw
    FROM numbers(47*8*140) n
    INNER JOIN next_campaigns c ON c.campaign_id=1+intDiv(n.number % (8*140),140)
    WHERE addDays(subtractDays(anchor,46),intDiv(n.number,8*140)) BETWEEN c.start_date AND c.end_date
), outcomes AS (
    SELECT *, click_draw % 1000 < multiIf(campaign=2,4,campaign=7,210,90+9*campaign) AS clicked
    FROM journeys
)
SELECT journey*4+step,day,campaign,channel,
       arrayElement(['impression','click','conversion'],step),
       toDecimal64(
           multiIf(channel=4,0,step=1,3 + campaign,step=2,125 + campaign*16,
                   channel=3 AND step=3,350,0),2)/100,
       if(step=3,toDecimal64(29 + cityHash64(journey,'value')%47,2),toDecimal64(0,2)),
       arrayElement(['mobile','desktop','tablet'],1+context_draw%3),
       arrayElement(['RU','KZ','BY','AM'],1+intDiv(context_draw,3)%4),
       journey,toDateTime(day,'UTC')+second+step*17
FROM outcomes
ARRAY JOIN [1,2,3] AS step
WHERE step=1 OR (clicked AND (step=2 OR conversion_draw%100 < 15+2*campaign));
