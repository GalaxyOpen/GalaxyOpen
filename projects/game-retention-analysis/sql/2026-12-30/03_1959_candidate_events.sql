-- 2026-12-30 (KST) | 19:59 안내 / 신규 유저·세션·게임 진행 이벤트 후보 탐색 (세부 조회 결과 미기록)
-- BigQuery Standard SQL | 공개 Flood-It! 샘플

SELECT
    event_name,
    COUNT(*) AS event_count,
    COUNT(DISTINCT user_pseudo_id) AS user_count
FROM `firebase-public-project.analytics_153293282.events_*`
WHERE REGEXP_CONTAINS(
    LOWER(event_name),
    r'first|session|level|tutorial|engagement|app_open'
)
GROUP BY event_name
ORDER BY event_count DESC;
