-- 2026-12-31 (KST) | 12:23 결과 확인 / 전체 D1 및 공통 코호트 비율
-- BigQuery Standard SQL | 공개 Flood-It! 샘플

WITH new_users AS (
    SELECT
        user_pseudo_id,
        MIN(PARSE_DATE('%Y%m%d', event_date)) AS first_open_date
    FROM `firebase-public-project.analytics_153293282.events_*`
    WHERE event_name = 'first_open'
    GROUP BY user_pseudo_id
),

session_days AS (
    SELECT DISTINCT
        user_pseudo_id,
        PARSE_DATE('%Y%m%d', event_date) AS session_date
    FROM `firebase-public-project.analytics_153293282.events_*`
    WHERE event_name = 'session_start'
),

cohort_counts AS (
    SELECT
        n.first_open_date,
        COUNT(*) AS new_user_count,
        COUNT(d1.user_pseudo_id) AS d1_returned_users,
        COUNT(d7.user_pseudo_id) AS d7_returned_users
    FROM new_users AS n
    LEFT JOIN session_days AS d1
        ON n.user_pseudo_id = d1.user_pseudo_id
        AND d1.session_date = DATE_ADD(n.first_open_date, INTERVAL 1 DAY)
    LEFT JOIN session_days AS d7
        ON n.user_pseudo_id = d7.user_pseudo_id
        AND d7.session_date = DATE_ADD(n.first_open_date, INTERVAL 7 DAY)
    WHERE n.first_open_date < DATE '2018-10-03'
    GROUP BY n.first_open_date
),

summary AS (
    SELECT
        'D1 전체' AS metric,
        SUM(new_user_count) AS eligible_users,
        SUM(d1_returned_users) AS returned_users
    FROM cohort_counts

    UNION ALL

    SELECT
        'D1 공통기간',
        SUM(new_user_count),
        SUM(d1_returned_users)
    FROM cohort_counts
    WHERE first_open_date <= DATE '2018-09-26'

    UNION ALL

    SELECT
        'D7 공통기간',
        SUM(new_user_count),
        SUM(d7_returned_users)
    FROM cohort_counts
    WHERE first_open_date <= DATE '2018-09-26'
)

SELECT
    metric,
    eligible_users,
    returned_users,
    ROUND(
        SAFE_DIVIDE(returned_users, eligible_users) * 100,
        2
    ) AS retention_pct
FROM summary
ORDER BY metric;
