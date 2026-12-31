-- 2026-12-30 (KST) | 20:36 결과 확인 / 첫 실행 날짜별 신규 유저 코호트 집계
-- BigQuery Standard SQL | 공개 Flood-It! 샘플

WITH new_users AS (
    SELECT
        user_pseudo_id,
        MIN(PARSE_DATE('%Y%m%d', event_date)) AS first_open_date
    FROM `firebase-public-project.analytics_153293282.events_*`
    WHERE event_name = 'first_open'
    GROUP BY user_pseudo_id
)

SELECT
    first_open_date,
    COUNT(*) AS new_user_count
FROM new_users
GROUP BY first_open_date
ORDER BY first_open_date;
