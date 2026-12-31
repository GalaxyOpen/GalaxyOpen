-- 2026-12-30 (KST) | 19:52 결과 확인 / 공개 로그 데이터 규모 확인
-- BigQuery Standard SQL | 공개 Flood-It! 샘플

SELECT
    COUNT(*) AS event_count,
    COUNT(DISTINCT user_pseudo_id) AS user_count,
    MIN(event_date) AS start_date,
    MAX(event_date) AS end_date,
    COUNT(DISTINCT event_date) AS day_count
FROM `firebase-public-project.analytics_153293282.events_*`;
