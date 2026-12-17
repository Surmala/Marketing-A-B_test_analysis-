USE marketing_ab_testing;
DROP TABLE IF EXISTS marketing_ab;

 SELECT *
 FROM marketing_ab
 LIMIT 10;
 
 -- no of rows
 SELECT COUNT(*)
 FROM marketing_ab;
 
 -- how are users spit between the two groups
 SELECT 
	test_group,
    COUNT(*) AS users,
	ROUND(100.0* COUNT(*)/SUM(COUNT(*))OVER(),2) AS pct_of_total
 FROM marketing_ab
 GROUP BY test_group;
 
 -- conversion rate
 SELECT test_group,
 COUNT(*) AS total_users,
 SUM(CASE WHEN converted='TRUE' THEN 1 ELSE 0 END) AS converted_users,
 ROUND(SUM(CASE WHEN converted='TRUE' THEN 1 ELSE 0 END)*100.0/COUNT(*),2)AS conversion_pct_rate
 FROM marketing_ab
 GROUP BY test_group;
 
 SELECT 
	test_group,
    ROUND(AVG(total_ads),1)AS avg_ads_seen,
    MIN(total_ads)AS min_ads,
    MAX(total_ads)AS max_ads
    FROM marketing_ab
    GROUP BY test_group;
    
    WITH ranked AS (
    SELECT
        test_group,
        total_ads,
        ROW_NUMBER() OVER (
            PARTITION BY test_group
            ORDER BY total_ads
        ) AS rn,
        COUNT(*) OVER (
            PARTITION BY test_group
        ) AS total_count
    FROM marketing_ab
)
SELECT
    test_group,
    ROUND(AVG(total_ads), 1) AS median_ads
FROM ranked
WHERE rn IN (
    FLOOR((total_count + 1) / 2),
    FLOOR((total_count + 2) / 2)
)
GROUP BY test_group;

SELECT total_ads
FROM marketing_ab
LIMIT 10;

-- conversion by ad volume
SELECT
COUNT(*)AS users,
	CASE 
		WHEN total_ads BETWEEN 1 AND 10 THEN '1-10 ads'
		WHEN total_ads BETWEEN 11 AND 50 THEN '11-50 ads'
		WHEN total_ads BETWEEN 51 AND 100 THEN '51-100 ads'
    ELSE '100+ ads'
    END AS ads_bucket,
    ROUND(SUM(CASE WHEN converted ='TRUE' THEN 1 ELSE 0 END)*100.0/COUNT(*),2)AS conversion_pct_rate
    FROM marketing_ab
    WHERE test_group ='ad'
    GROUP BY ads_bucket
    ORDER BY MIN(total_ads);
    
    -- best day and best hour to show ads
    SELECT most_ads_day,
    COUNT(*) AS users,
    SUM(CASE WHEN converted='TRUE' THEN 1 ELSE 0 END )AS conversions,
    ROUND(SUM(CASE WHEN converted='TRUE' THEN 1 ELSE 0 END)*100.0/COUNT(*),2)AS conversion_rate_pct
    FROM marketing_ab
    WHERE test_group='ad'
    GROUP BY most_ads_day
    ORDER BY conversion_rate_pct DESC;
    
    SELECT most_ads_hour,
    COUNT(*) AS users,
    SUM(CASE WHEN converted='TRUE' THEN 1 ELSE 0 END)AS conversions,
    ROUND(SUM(CASE WHEN converted='TRUE' THEN 1 ELSE 0 END)*100.0/COUNT(*),2)AS conversion_rate_pct
    FROM marketing_ab
    WHERE test_group='ad'
    GROUP BY most_ads_hour
    ORDER BY conversion_rate_pct DESC
    LIMIT 5;


-- SUMMARIZING 
SELECT 
    test_group,
    COUNT(*) AS total_users,
    SUM(CASE WHEN converted = 'TRUE' THEN 1 ELSE 0 END) AS conversions,
    ROUND(
        SUM(CASE WHEN converted = 'TRUE' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 
        2
    ) AS conversion_rate_pct,
    ROUND(AVG(total_ads), 1) AS avg_ads_seen
FROM marketing_ab
GROUP BY test_group;
    
 
