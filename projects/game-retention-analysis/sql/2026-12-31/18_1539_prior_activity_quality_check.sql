-- 2026-12-31 15:39 KST: 사용자 실행 결과 확인
-- 사용자 제안 검증: 6회 이상 레벨 시작 그룹의 최초 실행일 이전 활동 기록 여부
-- 전체 3,998 중 11, 6회 이상 1,857 중 1. 분모 검증 PASS.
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
        COUNTIF(
            PARSE_DATE('%Y%m%d', e.event_date) = n.first_open_date
            AND e.event_name IN ('level_start', 'level_start_quickplay')
        ) AS start_count,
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
    GROUP BY n.user_pseudo_id
),

group_summary AS (
    SELECT
        CASE
            WHEN start_count = 0 THEN '0'
            WHEN start_count = 1 THEN '1'
            WHEN start_count <= 5 THEN '2-5'
            ELSE '6+'
        END AS start_band,
        COUNT(*) AS user_count,
        COUNTIF(prior_activity_count > 0) AS prior_activity_users
    FROM user_history
    GROUP BY start_band
),

report AS (
    SELECT * FROM group_summary
    UNION ALL
    SELECT
        'TOTAL',
        SUM(user_count),
        SUM(prior_activity_users)
    FROM group_summary
)

SELECT
    start_band,
    user_count,
    prior_activity_users,
    ROUND(SAFE_DIVIDE(prior_activity_users, user_count) * 100, 2) AS prior_activity_pct,
    CASE
        WHEN start_band = 'TOTAL' THEN IF(user_count = 3998, 'PASS', 'CHECK')
        WHEN start_band = '6+' THEN IF(user_count = 1857, 'PASS', 'CHECK')
    END AS validation_result
FROM report
ORDER BY
    CASE WHEN start_band = 'TOTAL' THEN 1 ELSE 0 END,
    start_band;
