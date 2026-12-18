# Отчёт по практической работе №2

## 1. Титульный лист

* **Проект:** `student_dwh`
* **Выполнил(а):** [Кардаш Ярослав Константинович]
* **Группа:** БД-251м
* **Вариант:** 30 (`mart_pareto_customer_analysis`)

## 2. Архитектура DWH

![Граф зависимостей (lineage) из dbt docs](screenshots/lineage_graph.png)

## 3. Ключевые фрагменты кода

### `stg_orders.sql`

~~~~sql
SELECT
    "order_id",
    ("order_date")::date AS order_date,
    ("ship_date")::date AS ship_date,
    "ship_mode",
    "customer_id",
    "customer_name",
    "segment",
    "country",
    "city",
    "state",
    CASE
        WHEN "city" = 'Burlington' AND "postal_code" IS NULL THEN '05401'
        ELSE "postal_code"
    END AS postal_code,
    "region",
    "product_id",
    "category",
    "subcategory" AS sub_category,
    "product_name",
    "sales",
    "quantity",
    "discount",
    "profit"
FROM {{ source('stg', 'orders') }}
~~~~

### `sales_fact.sql`

~~~~sql
SELECT
    cd.cust_id,
    pd.prod_id,
    sd.ship_id,
    gd.geo_id,
    to_char(o.order_date, 'yyyymmdd')::int AS order_date_id,
    to_char(o.ship_date, 'yyyymmdd')::int AS ship_date_id,
    o.order_id,
    o.sales,
    o.profit,
    o.quantity,
    o.discount
FROM {{ ref('stg_orders') }} AS o
LEFT JOIN {{ ref('customer_dim') }} AS cd ON o.customer_id = cd.customer_id
LEFT JOIN {{ ref('product_dim') }} AS pd ON o.product_id = pd.product_id
LEFT JOIN {{ ref('shipping_dim') }} AS sd ON o.ship_mode = sd.ship_mode
LEFT JOIN {{ ref('geo_dim') }} AS gd ON o.postal_code = gd.postal_code AND o.city = gd.city AND o.state = gd.state
~~~~

### `mart_pareto_customer_analysis.sql`

~~~~sql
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
~~~~

### `schema.yml`

~~~~yaml
version: 2

models:
  - name: shipping_dim
    columns:
      - name: ship_id
        tests:
          - unique
          - not_null

  - name: customer_dim
    columns:
      - name: cust_id
        tests:
          - unique
          - not_null

  - name: geo_dim
    columns:
      - name: geo_id
        tests:
          - unique
          - not_null

  - name: product_dim
    columns:
      - name: prod_id
        tests:
          - unique
          - not_null

  - name: sales_fact
    columns:
      - name: cust_id
        tests:
          - relationships:
              arguments:
                to: ref('customer_dim')
                field: cust_id

  - name: mart_pareto_customer_analysis
    columns:
      - name: top_20_pct_customers_count
        tests:
          - not_null
      - name: top_20_pct_revenue_share
        tests:
          - not_null
~~~~

## 4. Результаты

### Успешное выполнение `dbt run` и `dbt test`

![dbt run и dbt test](screenshots/dbt_run_test.png)

### Данные из витрины `mart_pareto_customer_analysis`

![Данные из mart_pareto_customer_analysis](screenshots/mart_pareto.png)

## 5. Выводы

По сравнению с написанием DDL- и DML-скриптов вручную `dbt` даёт несколько практических преимуществ при реализации DWH:

* **Управление зависимостями и порядком сборки:** макросы `ref()` и `source()` автоматически строят граф (lineage) и задают порядок выполнения моделей, избавляя от ручной нумерации скриптов.
* **Единая конфигурация материализации:** типы объектов (`view` для `stg`, `table` для витрин) и целевые схемы задаются декларативно в `dbt_project.yml` и макросах, а не дублируются в каждом SQL-файле.
* **Встроенные проверки качества данных:** декларативные тесты (`unique`, `not_null`, `relationships`) в `schema.yml` запускаются одной командой `dbt test` и фиксируют нарушения целостности до публикации витрин.
* **Воспроизводимость и документация:** шаблонный SQL (Jinja), версионирование в Git и автогенерация `dbt docs` упрощают поддержку и передачу проекта.
