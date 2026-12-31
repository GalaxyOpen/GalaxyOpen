-- 2026-12-31 (KST) | 12:17 결과 확인 / D7 관측 기간 및 NULL 처리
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
    COUNT(d1.user_pseudo_id) AS d1_returned_users,
    ROUND(
        SAFE_DIVIDE(COUNT(d1.user_pseudo_id), COUNT(*)) * 100,
        2
    ) AS d1_retention_pct,
    CASE
        WHEN n.first_open_date <= DATE '2018-09-26'
        THEN COUNT(d7.user_pseudo_id)
    END AS d7_returned_users,
    CASE
        WHEN n.first_open_date <= DATE '2018-09-26'
        THEN ROUND(
            SAFE_DIVIDE(COUNT(d7.user_pseudo_id), COUNT(*)) * 100,
            2
        )
    END AS d7_retention_pct
FROM new_users AS n
LEFT JOIN session_days AS d1
    ON n.user_pseudo_id = d1.user_pseudo_id
    AND d1.session_date = DATE_ADD(n.first_open_date, INTERVAL 1 DAY)
LEFT JOIN session_days AS d7
    ON n.user_pseudo_id = d7.user_pseudo_id
    AND d7.session_date = DATE_ADD(n.first_open_date, INTERVAL 7 DAY)
WHERE n.first_open_date < DATE '2018-10-03'
GROUP BY n.first_open_date
ORDER BY n.first_open_date;
