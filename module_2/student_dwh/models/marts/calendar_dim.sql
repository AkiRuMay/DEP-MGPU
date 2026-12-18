SELECT
    to_char(date, 'yyyymmdd')::int AS dateid,
    extract('year' FROM date)::int AS year,
    extract('quarter' FROM date)::int AS quarter,
    extract('month' FROM date)::int AS month,
    extract('week' FROM date)::int AS week,
    date::date,
    to_char(date, 'dy') AS week_day,
    CASE
        WHEN extract('day' FROM (date + interval '2 month - 1 day')) = 29 THEN 'leap'
        ELSE 'not leap'
    END AS leap
FROM generate_series(
    date '2010-01-01',
    date '2030-12-31',
    interval '1 day'
) AS t(date)
