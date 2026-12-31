-- 2026-12-31 15:13 KST: 사용자 실행 확인
-- 사용자 요구: 총계 표시 및 수동 대조 과정 개선
-- TOTAL 3,998 / 718 / 17.96% / 191 / 4.78%, validation_result = PASS
-- 고정 샘플 및 관측기간에 한정된 검증 기준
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
),

group_summary AS (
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
        COUNT(d7.user_pseudo_id) AS d7_returned_users
    FROM first_day_actions AS a
    LEFT JOIN session_days AS d1
        ON a.user_pseudo_id = d1.user_pseudo_id
        AND d1.session_date = DATE_ADD(a.first_open_date, INTERVAL 1 DAY)
    LEFT JOIN session_days AS d7
        ON a.user_pseudo_id = d7.user_pseudo_id
        AND d7.session_date = DATE_ADD(a.first_open_date, INTERVAL 7 DAY)
    GROUP BY start_band, behavior_group
),

report AS (
    SELECT * FROM group_summary

    UNION ALL

    SELECT
        'TOTAL',
        'all_users',
        SUM(user_count),
        SUM(d1_returned_users),
        SUM(d7_returned_users)
    FROM group_summary
)

SELECT
    start_band,
    behavior_group,
    user_count,
    d1_returned_users,
    ROUND(SAFE_DIVIDE(d1_returned_users, user_count) * 100, 2) AS d1_retention_pct,
    d7_returned_users,
    ROUND(SAFE_DIVIDE(d7_returned_users, user_count) * 100, 2) AS d7_retention_pct,
    CASE
        WHEN start_band = 'TOTAL' THEN
            IF(user_count = 3998
                AND d1_returned_users = 718
                AND d7_returned_users = 191,
                'PASS', 'CHECK')
    END AS validation_result
FROM report
ORDER BY
    CASE WHEN start_band = 'TOTAL' THEN 1 ELSE 0 END,
    start_band,
    behavior_group;
