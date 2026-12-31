-- 2026-12-30 (KST) | 20:10 결과 확인 / 핵심 이벤트 및 사용자 ID 누락 검사
-- BigQuery Standard SQL | 공개 Flood-It! 샘플

SELECT
    event_name,
    COUNT(*) AS event_count,
    COUNT(DISTINCT user_pseudo_id) AS user_count,
    COUNTIF(
        user_pseudo_id IS NULL
        OR TRIM(user_pseudo_id) = ''
    ) AS missing_user_id_count
FROM `firebase-public-project.analytics_153293282.events_*`
WHERE event_name IN (
    'first_open',
    'session_start',
    'user_engagement'
)
GROUP BY event_name;
