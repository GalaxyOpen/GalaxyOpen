-- 2026-12-30 (KST) | 20:48 결과 확인 / 2018-07-25 코호트의 D1 리텐션 검증
-- BigQuery Standard SQL | 공개 Flood-It! 샘플

WITH new_users AS (
    SELECT
        user_pseudo_id,
        MIN(PARSE_DATE('%Y%m%d', event_date)) AS first_open_date
    FROM `firebase-public-project.analytics_153293282.events_*`
    WHERE event_name = 'first_open'
    GROUP BY user_pseudo_id
),

next_day_users AS (
    SELECT DISTINCT user_pseudo_id
    FROM `firebase-public-project.analytics_153293282.events_*`
    WHERE event_name = 'session_start'
      AND event_date = '20180726'
)

SELECT
    COUNT(*) AS new_user_count,
    COUNT(a.user_pseudo_id) AS returned_users,
    ROUND(
        SAFE_DIVIDE(COUNT(a.user_pseudo_id), COUNT(*)) * 100,
        2
    ) AS d1_retention_pct
FROM new_users AS n
LEFT JOIN next_day_users AS a
    ON n.user_pseudo_id = a.user_pseudo_id
WHERE n.first_open_date = DATE '2018-07-25';
