-- 2026-12-30 (KST) | 19:56 결과 확인 / 이벤트 종류별 로그 수 및 고유 ID 수
-- BigQuery Standard SQL | 공개 Flood-It! 샘플

SELECT
    event_name,
    COUNT(*) AS event_count,
    COUNT(DISTINCT user_pseudo_id) AS user_count
FROM `firebase-public-project.analytics_153293282.events_*`
GROUP BY event_name
ORDER BY event_count DESC;
