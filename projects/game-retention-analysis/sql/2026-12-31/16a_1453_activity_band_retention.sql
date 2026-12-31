-- 2026-12-31 14:53 KST: 초안 안내 (별도 결과 미기록)
-- 목적: 활동량 구간별 완료 그룹과 미완료 그룹 비교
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
        n.first_open_date,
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
    GROUP BY n.user_pseudo_id, n.first_open_date
),

session_days AS (
    SELECT DISTINCT
        user_pseudo_id,
        PARSE_DATE('%Y%m%d', event_date) AS session_date
    FROM `firebase-public-project.analytics_153293282.events_*`
    WHERE event_name = 'session_start'
)

SELECT
    CASE
        WHEN a.start_count = 0 THEN '0'
        WHEN a.start_count = 1 THEN '1'
        WHEN a.start_count <= 5 THEN '2-5'
        ELSE '6+'
    END AS start_band,
    CASE
        WHEN a.complete_count > 0 THEN 'completed'
        WHEN a.start_count > 0 THEN 'started_no_completion'
        ELSE 'no_start_or_completion'
    END AS behavior_group,
    COUNT(*) AS user_count,
    COUNT(d1.user_pseudo_id) AS d1_returned_users,
    ROUND(SAFE_DIVIDE(COUNT(d1.user_pseudo_id), COUNT(*)) * 100, 2) AS d1_retention_pct,
    COUNT(d7.user_pseudo_id) AS d7_returned_users,
    ROUND(SAFE_DIVIDE(COUNT(d7.user_pseudo_id), COUNT(*)) * 100, 2) AS d7_retention_pct
FROM first_day_actions AS a
LEFT JOIN session_days AS d1
    ON a.user_pseudo_id = d1.user_pseudo_id
    AND d1.session_date = DATE_ADD(a.first_open_date, INTERVAL 1 DAY)
LEFT JOIN session_days AS d7
    ON a.user_pseudo_id = d7.user_pseudo_id
    AND d7.session_date = DATE_ADD(a.first_open_date, INTERVAL 7 DAY)
GROUP BY start_band, behavior_group
ORDER BY start_band, behavior_group;
