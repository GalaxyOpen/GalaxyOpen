-- 2026-12-31 15:50 KST: 사용자 실행 및 결과 확인
-- 목적: 이전 활동 기록 ID 11개 제외 전후 주요 리텐션의 민감도 비교
-- 기존 3,998 / 718 / 191, 제외 3,987 / 713 / 189, 두 TOTAL PASS
WITH new_users AS (
    SELECT
        user_pseudo_id,
        MIN(PARSE_DATE('%Y%m%d', event_date)) AS first_open_date
    FROM `firebase-public-project.analytics_153293282.events_*`
    WHERE event_name = 'first_open'
    GROUP BY user_pseudo_id
),

user_history AS (
    SELECT
        n.user_pseudo_id,
        n.first_open_date,
        COUNTIF(
            PARSE_DATE('%Y%m%d', e.event_date) = n.first_open_date
            AND e.event_name IN ('level_start', 'level_start_quickplay')
        ) AS start_count,
        COUNTIF(
            PARSE_DATE('%Y%m%d', e.event_date) = n.first_open_date
            AND e.event_name IN ('level_complete', 'level_complete_quickplay')
        ) AS complete_count,
        COUNTIF(
            PARSE_DATE('%Y%m%d', e.event_date) < n.first_open_date
        ) AS prior_activity_count
    FROM new_users AS n
    LEFT JOIN `firebase-public-project.analytics_153293282.events_*` AS e
        ON n.user_pseudo_id = e.user_pseudo_id
        AND PARSE_DATE('%Y%m%d', e.event_date) <= n.first_open_date
        AND e.event_name IN (
            'session_start', 'user_engagement',
            'level_start', 'level_start_quickplay',
            'level_complete', 'level_complete_quickplay',
            'level_fail', 'level_fail_quickplay'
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

user_metrics AS (
    SELECT
        h.user_pseudo_id,
        h.prior_activity_count,
        CASE
            WHEN h.complete_count > 0 THEN 'completed'
            WHEN h.start_count > 0 THEN 'started_no_completion'
            ELSE 'no_start_or_completion'
        END AS behavior_group,
        IF(d1.user_pseudo_id IS NOT NULL, 1, 0) AS d1_returned,
        IF(d7.user_pseudo_id IS NOT NULL, 1, 0) AS d7_returned
    FROM user_history AS h
    LEFT JOIN session_days AS d1
        ON h.user_pseudo_id = d1.user_pseudo_id
        AND d1.session_date = DATE_ADD(h.first_open_date, INTERVAL 1 DAY)
    LEFT JOIN session_days AS d7
        ON h.user_pseudo_id = d7.user_pseudo_id
        AND d7.session_date = DATE_ADD(h.first_open_date, INTERVAL 7 DAY)
),

scenario_users AS (
    SELECT 'all_users' AS scenario, * FROM user_metrics
    UNION ALL
    SELECT 'exclude_prior' AS scenario, * FROM user_metrics
    WHERE prior_activity_count = 0
),

group_summary AS (
    SELECT
        scenario,
        behavior_group,
        COUNT(*) AS user_count,
        SUM(d1_returned) AS d1_returned_users,
        SUM(d7_returned) AS d7_returned_users
    FROM scenario_users
    GROUP BY scenario, behavior_group
),

report AS (
    SELECT * FROM group_summary
    UNION ALL
    SELECT
        scenario,
        'TOTAL',
        SUM(user_count),
        SUM(d1_returned_users),
        SUM(d7_returned_users)
    FROM group_summary
    GROUP BY scenario
)

SELECT
    scenario,
    behavior_group,
    user_count,
    d1_returned_users,
    ROUND(SAFE_DIVIDE(d1_returned_users, user_count) * 100, 2) AS d1_retention_pct,
    d7_returned_users,
    ROUND(SAFE_DIVIDE(d7_returned_users, user_count) * 100, 2) AS d7_retention_pct,
    CASE
        WHEN behavior_group = 'TOTAL' AND scenario = 'all_users' THEN
            IF(user_count = 3998 AND d1_returned_users = 718
                AND d7_returned_users = 191, 'PASS', 'CHECK')
        WHEN behavior_group = 'TOTAL' AND scenario = 'exclude_prior' THEN
            IF(user_count = 3987
                AND d1_returned_users BETWEEN 707 AND 718
                AND d7_returned_users BETWEEN 180 AND 191, 'PASS', 'CHECK')
    END AS validation_result
FROM report
ORDER BY
    scenario,
    CASE WHEN behavior_group = 'TOTAL' THEN 1 ELSE 0 END,
    behavior_group;
