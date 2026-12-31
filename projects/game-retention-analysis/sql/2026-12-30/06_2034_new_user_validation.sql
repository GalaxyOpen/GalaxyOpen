-- 2026-12-30 (KST) | 20:34 결과 확인 / ID별 최초 관측 날짜와 신규 ID 수 검증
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
    COUNT(*) AS new_user_count,
    MIN(first_open_date) AS start_date,
    MAX(first_open_date) AS end_date
FROM new_users;
