WITH customer_metrics AS (
    SELECT
        c.cust_id,
        c.customer_name,
        SUM(f.sales) AS total_sales,
        SUM(f.profit) AS total_profit
    FROM {{ ref('sales_fact') }} AS f
    INNER JOIN {{ ref('customer_dim') }} AS c
        ON f.cust_id = c.cust_id
    GROUP BY c.cust_id, c.customer_name
),
ranked_customers AS (
    SELECT
        cust_id,
        customer_name,
        total_sales,
        total_profit,
        NTILE(5) OVER (ORDER BY total_profit DESC) AS profit_quintile
    FROM customer_metrics
),
totals AS (
    SELECT SUM(total_sales) AS grand_total_sales
    FROM customer_metrics
)
SELECT
    COUNT(*) FILTER (WHERE profit_quintile = 1) AS top_20_pct_customers_count,
    COUNT(*) AS total_customers_count,
    SUM(total_sales) FILTER (WHERE profit_quintile = 1) AS top_20_pct_sales,
    MAX(t.grand_total_sales) AS total_sales,
    ROUND(
        (SUM(total_sales) FILTER (WHERE profit_quintile = 1)::numeric
         / NULLIF(MAX(t.grand_total_sales), 0)::numeric) * 100,
        2
    ) AS top_20_pct_revenue_share
FROM ranked_customers
CROSS JOIN totals AS t
