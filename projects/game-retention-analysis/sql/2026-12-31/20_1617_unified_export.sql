-- 2026-12-31 16:17 KST: 통합 CSV 미리보기 확인
-- 목적: 분석 결과를 단일 CSV로 내보내기, 원시 ID 미포함
-- 137행, 13열, 주요 기준 3개 PASS. 분석 유형별로 필터링해 사용.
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
        COUNTIF(PARSE_DATE('%Y%m%d', e.event_date) = n.first_open_date
            AND e.event_name = 'level_start') AS normal_count,
        COUNTIF(PARSE_DATE('%Y%m%d', e.event_date) = n.first_open_date
            AND e.event_name = 'level_start_quickplay') AS quickplay_count,
        COUNTIF(PARSE_DATE('%Y%m%d', e.event_date) = n.first_open_date
            AND e.event_name IN ('level_complete', 'level_complete_quickplay')) AS complete_count,
        COUNTIF(PARSE_DATE('%Y%m%d', e.event_date) < n.first_open_date) AS prior_activity_count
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
        h.*,
        h.first_open_date <= DATE '2018-10-02' AS d1_eligible,
        h.first_open_date <= DATE '2018-09-26' AS d7_eligible,
        d1.user_pseudo_id IS NOT NULL AS d1_returned,
        d7.user_pseudo_id IS NOT NULL AS d7_returned,
        CASE
            WHEN h.complete_count > 0 THEN 'completed'
            WHEN h.normal_count + h.quickplay_count > 0 THEN 'started_no_completion'
            ELSE 'no_start_or_completion'
        END AS behavior_group,
        CASE
            WHEN h.normal_count > 0 AND h.quickplay_count > 0 THEN 'both_modes'
            WHEN h.normal_count > 0 THEN 'normal_only'
            WHEN h.quickplay_count > 0 THEN 'quickplay_only'
            ELSE 'no_start'
        END AS mode_group,
        CASE
            WHEN h.normal_count + h.quickplay_count = 0 THEN '0'
            WHEN h.normal_count + h.quickplay_count = 1 THEN '1'
            WHEN h.normal_count + h.quickplay_count <= 5 THEN '2-5'
            ELSE '6+'
        END AS start_band
    FROM user_history AS h
    LEFT JOIN session_days AS d1
        ON h.user_pseudo_id = d1.user_pseudo_id
        AND d1.session_date = DATE_ADD(h.first_open_date, INTERVAL 1 DAY)
    LEFT JOIN session_days AS d7
        ON h.user_pseudo_id = d7.user_pseudo_id
        AND d7.session_date = DATE_ADD(h.first_open_date, INTERVAL 7 DAY)
),

classified AS (
    SELECT
        u.*,
        label.analysis_type,
        label.group_name,
        label.subgroup
    FROM user_metrics AS u
    CROSS JOIN UNNEST([
        STRUCT('daily' AS analysis_type, CAST(u.first_open_date AS STRING) AS group_name, 'all' AS subgroup, TRUE AS in_scope),
        STRUCT('overall', 'all_eligible', 'all', TRUE),
        STRUCT('overall', 'common_period', 'all', u.d7_eligible),
        STRUCT('behavior', u.behavior_group, 'all', u.d7_eligible),
        STRUCT('activity', u.start_band, u.behavior_group, u.d7_eligible),
        STRUCT('mode', u.mode_group, 'all', u.d7_eligible),
        STRUCT('prior_activity', u.start_band, 'all', u.d7_eligible),
        STRUCT('sensitivity', u.behavior_group, 'all_users', u.d7_eligible),
        STRUCT('sensitivity', u.behavior_group, 'exclude_prior', u.d7_eligible AND u.prior_activity_count = 0),
        STRUCT('sensitivity', 'TOTAL', 'all_users', u.d7_eligible),
        STRUCT('sensitivity', 'TOTAL', 'exclude_prior', u.d7_eligible AND u.prior_activity_count = 0)
    ]) AS label
    WHERE label.in_scope
),

summary AS (
    SELECT
        analysis_type,
        group_name,
        subgroup,
        COUNT(*) AS user_count,
        COUNTIF(d1_eligible) AS d1_eligible_users,
        COUNTIF(d1_eligible AND d1_returned) AS d1_returned_users,
        COUNTIF(d7_eligible) AS d7_eligible_users,
        COUNTIF(d7_eligible AND d7_returned) AS d7_returned_users,
        COUNTIF(prior_activity_count > 0) AS prior_activity_users
    FROM classified
    GROUP BY analysis_type, group_name, subgroup
)

SELECT
    analysis_type,
    group_name,
    subgroup,
    user_count,
    d1_eligible_users,
    IF(d1_eligible_users = 0, NULL, d1_returned_users) AS d1_returned_users,
    ROUND(SAFE_DIVIDE(d1_returned_users, d1_eligible_users) * 100, 2) AS d1_retention_pct,
    d7_eligible_users,
    IF(d7_eligible_users = 0, NULL, d7_returned_users) AS d7_returned_users,
    ROUND(SAFE_DIVIDE(d7_returned_users, d7_eligible_users) * 100, 2) AS d7_retention_pct,
    prior_activity_users,
    ROUND(SAFE_DIVIDE(prior_activity_users, user_count) * 100, 2) AS prior_activity_pct,
    CASE
        WHEN analysis_type = 'overall' AND group_name = 'common_period' THEN
            IF(user_count = 3998 AND d1_returned_users = 718 AND d7_returned_users = 191, 'PASS', 'CHECK')
        WHEN analysis_type = 'overall' AND group_name = 'all_eligible' THEN
            IF(user_count = 4319 AND d1_eligible_users = 4251 AND d1_returned_users = 746, 'PASS', 'CHECK')
        WHEN analysis_type = 'sensitivity' AND group_name = 'TOTAL' AND subgroup = 'exclude_prior' THEN
            IF(user_count = 3987 AND d1_returned_users = 713 AND d7_returned_users = 189, 'PASS', 'CHECK')
    END AS validation_result
FROM summary
ORDER BY analysis_type, group_name, subgroup;
