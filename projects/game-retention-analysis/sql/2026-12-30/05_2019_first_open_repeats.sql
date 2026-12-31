-- 2026-12-30 (KST) | 20:19 결과 확인 / first_open 다회 발생 ID 및 날짜 확인
-- BigQuery Standard SQL | 공개 Flood-It! 샘플

SELECT
    COUNT(*) AS first_open_count,
    COUNT(DISTINCT event_date) AS distinct_days,
    MIN(event_date) AS first_date,
    MAX(event_date) AS last_date
FROM `firebase-public-project.analytics_153293282.events_*`
WHERE event_name = 'first_open'
GROUP BY user_pseudo_id
HAVING COUNT(*) > 1
ORDER BY first_open_count DESC;
