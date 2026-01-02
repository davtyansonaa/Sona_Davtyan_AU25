-- Task 1: Annual sales analysis by channel and region (1999-2001)

WITH regional_sales AS (
    SELECT 
        co.country_region,
        t.calendar_year,
        ch.channel_desc,
        SUM(s.amount_sold) AS amount_sold
    FROM sh.sales s
    JOIN sh.times t ON s.time_id = t.time_id
    JOIN sh.channels ch ON s.channel_id = ch.channel_id
    JOIN sh.customers cu ON s.cust_id = cu.cust_id
    JOIN sh.countries co ON cu.country_id = co.country_id
    WHERE t.calendar_year BETWEEN 1998 AND 2001
      AND co.country_region IN ('Americas', 'Asia', 'Europe')
    GROUP BY co.country_region, t.calendar_year, ch.channel_desc
),
regional_totals AS (
    SELECT 
        country_region,
        calendar_year,
        SUM(amount_sold) AS total_by_region_year
    FROM regional_sales
    GROUP BY country_region, calendar_year
),
calculated_metrics AS (
    SELECT 
        rs.country_region,
        rs.calendar_year,
        rs.channel_desc,
        rs.amount_sold,
        ROUND((rs.amount_sold / rt.total_by_region_year) * 100, 2) AS "% BY CHANNELS",
        ROUND(LAG(rs.amount_sold / rt.total_by_region_year * 100, 1) 
            OVER (PARTITION BY rs.country_region, rs.channel_desc 
                  ORDER BY rs.calendar_year), 2) AS "% PREVIOUS PERIOD",
        ROUND((rs.amount_sold / rt.total_by_region_year * 100) - 
            LAG(rs.amount_sold / rt.total_by_region_year * 100, 1) 
            OVER (PARTITION BY rs.country_region, rs.channel_desc 
                  ORDER BY rs.calendar_year), 2) AS "% DIFF"
    FROM regional_sales rs
    JOIN regional_totals rt 
        ON rs.country_region = rt.country_region 
        AND rs.calendar_year = rt.calendar_year
)
SELECT 
    country_region,
    calendar_year,
    channel_desc,
    amount_sold,
    "% BY CHANNELS",
    "% PREVIOUS PERIOD",
    "% DIFF"
FROM calculated_metrics
WHERE calendar_year BETWEEN 1999 AND 2001
ORDER BY country_region, calendar_year, channel_desc;


-- Task 2: Weekly sales report with cumulative sum and centered moving average

WITH daily_sales AS (
    SELECT 
        t.time_id,
        t.calendar_week_number,
        t.day_name,
        t.day_number_in_week,
        SUM(s.amount_sold) AS sales
    FROM sh.sales s
    JOIN sh.times t ON s.time_id = t.time_id
    WHERE t.calendar_year = 1999
      AND t.calendar_week_number IN (48, 49, 50, 51, 52)
    GROUP BY t.time_id, t.calendar_week_number, t.day_name, t.day_number_in_week
)
SELECT 
    time_id,
    calendar_week_number,
    day_name,
    sales,
    SUM(sales) OVER (
        PARTITION BY calendar_week_number
        ORDER BY time_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cum_sum,
    ROUND(
        CASE 
            WHEN day_number_in_week = 1 THEN  -- Monday
                AVG(sales) OVER (ORDER BY time_id ROWS BETWEEN 3 PRECEDING AND 1 FOLLOWING)
            WHEN day_number_in_week = 5 THEN  -- Friday
                AVG(sales) OVER (ORDER BY time_id ROWS BETWEEN 1 PRECEDING AND 3 FOLLOWING)
            ELSE 
                AVG(sales) OVER (ORDER BY time_id ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING)
        END, 2
    ) AS centered_3_day_avg
FROM daily_sales
WHERE calendar_week_number IN (49, 50, 51)
ORDER BY time_id;


-- Task 3: Window functions with frame clauses (RANGE, ROWS, GROUPS)

-- Example 1: ROWS - Running total of sales with fixed physical row offset
-- using when you need exact control over the number of rows in the window
-- Explanation of example: This query shows daily Electronics sales for January 2000, calculating a 3-day 
-- rolling sum and average using exactly 3 physical rows (current day + 2 previous days).
-- ROWS ensures we always look at exactly 3 days, even if some days have identical sales values.

WITH daily_product_sales AS (
    SELECT 
        t.time_id,
        t.day_number_in_month,
        t.calendar_month_number,
        p.prod_category,
        SUM(s.amount_sold) AS daily_sales
    FROM sh.sales s
    JOIN sh.times t ON s.time_id = t.time_id
    JOIN sh.products p ON s.prod_id = p.prod_id
    WHERE t.calendar_year = 2000
      AND t.calendar_month_number = 1
      AND p.prod_category = 'Electronics'
    GROUP BY t.time_id, t.day_number_in_month, t.calendar_month_number, p.prod_category
)
SELECT 
    time_id,
    calendar_month_number,
    day_number_in_month,
    prod_category,
    daily_sales,
    SUM(daily_sales) OVER (
        PARTITION BY prod_category
        ORDER BY time_id
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ) AS rolling_3_day_sum_rows,
    ROUND(AVG(daily_sales) OVER (
        PARTITION BY prod_category
        ORDER BY time_id
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 2) AS rolling_3_day_avg_rows
FROM daily_product_sales
ORDER BY time_id;


-- Example 2: RANGE: Sales within a value-based range
-- Handles duplicates or ties by including all rows with the same ORDER BY value
-- Explanation of example: This query displays Direct Sales channel data for Q1 2000, computing a 7-day 
-- rolling sum based on a calculated day offset. RANGE includes all sales within a numeric 
-- range of 6 days before the current day, automatically handling any duplicate day values

WITH dated_sales AS (
    SELECT 
        t.time_id,
        t.calendar_month_number,
        t.day_number_in_month,
        (t.calendar_month_number - 1) * 31 + t.day_number_in_month AS day_offset,
        ch.channel_desc,
        SUM(s.amount_sold) AS daily_sales
    FROM sh.sales s
    JOIN sh.times t ON s.time_id = t.time_id
    JOIN sh.channels ch ON s.channel_id = ch.channel_id
    WHERE t.calendar_year = 2000
      AND t.calendar_quarter_number = 1
      AND ch.channel_desc = 'Direct Sales'
    GROUP BY t.time_id, t.calendar_month_number, t.day_number_in_month, ch.channel_desc
)
SELECT 
    time_id,
    calendar_month_number,
    day_number_in_month,
    day_offset,
    channel_desc,
    daily_sales,
    SUM(daily_sales) OVER (
        PARTITION BY channel_desc
        ORDER BY day_offset
        RANGE BETWEEN 6 PRECEDING AND CURRENT ROW
    ) AS sales_last_7_days_range,
    COUNT(*) OVER (
        PARTITION BY channel_desc
        ORDER BY day_offset
        RANGE BETWEEN 6 PRECEDING AND CURRENT ROW
    ) AS days_included_in_range
FROM dated_sales
ORDER BY time_id;



-- Example 3: GROUPS - Aggregation by groups of tied values
-- using when you want to work with distinct groups of ORDER BY values
--Explanation of example: This query ranks weekly sales by channel for the first 10 weeks of 2000, then 
-- calculates the sum across adjacent rank groups (one rank above, current rank, one rank below).
-- GROUPS treats all weeks with the same sales rank as one unit, regardless of how many actual rows share that rank.

WITH weekly_channel_sales AS (
    SELECT 
        t.calendar_year,
        t.calendar_week_number,
        ch.channel_desc,
        SUM(s.amount_sold) AS weekly_sales,
        RANK() OVER (
            PARTITION BY t.calendar_year
            ORDER BY SUM(s.amount_sold) DESC
        ) AS sales_rank
    FROM sh.sales s
    JOIN sh.times t ON s.time_id = t.time_id
    JOIN sh.channels ch ON s.channel_id = ch.channel_id
    WHERE t.calendar_year = 2000
    GROUP BY t.calendar_year, t.calendar_week_number, ch.channel_desc
)
SELECT 
    calendar_year,
    calendar_week_number,
    channel_desc,
    weekly_sales,
    sales_rank,
    SUM(weekly_sales) OVER (
        PARTITION BY calendar_year
        ORDER BY sales_rank
        GROUPS BETWEEN 1 PRECEDING AND 1 FOLLOWING
    ) AS sum_adjacent_rank_groups,
    COUNT(*) OVER (
        PARTITION BY calendar_year
        ORDER BY sales_rank
        GROUPS BETWEEN 1 PRECEDING AND 1 FOLLOWING
    ) AS rows_in_rank_groups
FROM weekly_channel_sales
WHERE calendar_week_number BETWEEN 1 AND 10
ORDER BY calendar_year, sales_rank, calendar_week_number;