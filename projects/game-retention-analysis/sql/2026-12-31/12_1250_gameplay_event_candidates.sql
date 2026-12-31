-- 2026-12-31 12:50 KST: 결과 확인
-- 목적: 플레이 행동 관련 실제 이벤트 후보 탐색
SELECT
    event_name,
    COUNT(*) AS event_count,
    COUNT(DISTINCT user_pseudo_id) AS user_count
FROM `firebase-public-project.analytics_153293282.events_*`
WHERE REGEXP_CONTAINS(
    LOWER(event_name),
    r'level|tutorial|game|round|play'
)
GROUP BY event_name
ORDER BY event_count DESC;
