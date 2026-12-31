-- 2026-12-31 14:40 KST: 결과 확인
-- 목적: 첫날 행동 유형별 고유 ID 분류 및 3,998개 분모 검증
WITH new_users AS (
    SELECT
        user_pseudo_id,
        MIN(PARSE_DATE('%Y%m%d', event_date)) AS first_open_date
    FROM `firebase-public-project.analytics_153293282.events_*`
    WHERE event_name = 'first_open'
    GROUP BY user_pseudo_id
),

first_day_actions AS (
    SELECT
        n.user_pseudo_id,
        COUNTIF(e.event_name IN (
            'level_start', 'level_start_quickplay'
        )) AS start_count,
        COUNTIF(e.event_name IN (
            'level_complete', 'level_complete_quickplay'
        )) AS complete_count
    FROM new_users AS n
    LEFT JOIN `firebase-public-project.analytics_153293282.events_*` AS e
        ON n.user_pseudo_id = e.user_pseudo_id
        AND n.first_open_date = PARSE_DATE('%Y%m%d', e.event_date)
        AND e.event_name IN (
            'level_start', 'level_start_quickplay',
            'level_complete', 'level_complete_quickplay'
        )
    WHERE n.first_open_date <= DATE '2018-09-26'
    GROUP BY n.user_pseudo_id
)

SELECT
    CASE
        WHEN complete_count > 0 THEN 'completed'
        WHEN start_count > 0 THEN 'started_no_completion'
        ELSE 'no_start_or_completion'
    END AS behavior_group,
    COUNT(*) AS user_count
FROM first_day_actions
GROUP BY behavior_group
ORDER BY user_count DESC;
