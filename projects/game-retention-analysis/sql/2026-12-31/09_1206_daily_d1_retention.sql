-- 2026-12-31 (KST) | 12:06 결과 교차 검증 / 전체 코호트 D1
-- BigQuery Standard SQL | 공개 Flood-It! 샘플

WITH new_users AS (
    SELECT
        user_pseudo_id,
        MIN(PARSE_DATE('%Y%m%d', event_date)) AS first_open_date
    FROM `firebase-public-project.analytics_153293282.events_*`
    WHERE event_name = 'first_open'
    GROUP BY user_pseudo_id
),

session_days AS (
    SELECT DISTINCT
        user_pseudo_id,
        PARSE_DATE('%Y%m%d', event_date) AS session_date
    FROM `firebase-public-project.analytics_153293282.events_*`
    WHERE event_name = 'session_start'
)

SELECT
    n.first_open_date,
    COUNT(*) AS new_user_count,
    COUNT(s.user_pseudo_id) AS returned_users,
    ROUND(
        SAFE_DIVIDE(COUNT(s.user_pseudo_id), COUNT(*)) * 100,
        2
    ) AS d1_retention_pct
FROM new_users AS n
LEFT JOIN session_days AS s
    ON n.user_pseudo_id = s.user_pseudo_id
    AND s.session_date = DATE_ADD(n.first_open_date, INTERVAL 1 DAY)
WHERE n.first_open_date < DATE '2018-10-03'
GROUP BY n.first_open_date
ORDER BY n.first_open_date;
