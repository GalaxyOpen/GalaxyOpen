-- 2026-12-31 13:09 KST: 결과 확인
-- 목적: D7 관측 가능한 신규 코호트의 최초 실행일에 나타난 플레이 이벤트만 추출
-- INNER JOIN: 사용자 ID와 최초 실행일이 모두 일치하는 이벤트만 포함
-- 행동 기록이 없는 신규 ID를 분모에 포함하는 리텐션 분석에는 LEFT JOIN을 사용
WITH new_users AS (
    SELECT
        user_pseudo_id,
        MIN(PARSE_DATE('%Y%m%d', event_date)) AS first_open_date
    FROM `firebase-public-project.analytics_153293282.events_*`
    WHERE event_name = 'first_open'
    GROUP BY user_pseudo_id
)

SELECT
    e.event_name,
    COUNT(*) AS event_count,
    COUNT(DISTINCT e.user_pseudo_id) AS user_count
FROM new_users AS n
INNER JOIN `firebase-public-project.analytics_153293282.events_*` AS e
    ON n.user_pseudo_id = e.user_pseudo_id
    AND n.first_open_date = PARSE_DATE('%Y%m%d', e.event_date)
WHERE n.first_open_date <= DATE '2018-09-26'
    AND e.event_name IN (
        'level_start',
        'level_complete',
        'level_fail',
        'level_start_quickplay',
        'level_complete_quickplay',
        'level_fail_quickplay'
    )
GROUP BY e.event_name
ORDER BY event_count DESC;
