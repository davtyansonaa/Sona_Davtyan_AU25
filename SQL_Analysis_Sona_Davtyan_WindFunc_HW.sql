-- Task 1:Top 5 Customers per Channel with Sales Percentage
WITH customer_channel_sales AS (
    -- step 1: Aggregate total sales per customer per channel
    -- We join sales with customers and channels to get the necessary dimensions
    SELECT 
        cu.cust_id,
        cu.cust_first_name || ' ' || cu.cust_last_name AS customer_name,
        ch.channel_desc,
        SUM(s.amount_sold) AS total_sales
    FROM sh.sales s
    JOIN sh.customers cu ON s.cust_id = cu.cust_id
    JOIN sh.channels ch ON s.channel_id = ch.channel_id
    GROUP BY cu.cust_id, cu.cust_first_name, cu.cust_last_name, ch.channel_desc
),
channel_totals AS (
    -- step 2: Calculate total sales per channel for percentage calculation
    -- This CTE provides the denominator for our KPI
    SELECT 
        channel_desc,
        SUM(total_sales) AS channel_total_sales
    FROM customer_channel_sales
    GROUP BY channel_desc
),
ranked_customers AS (
    -- step 3: Rank customers within each channel using ROW_NUMBER()
    -- have chosen ROW_NUMBER() over RANK() to ensure exactly 5 customers per channel, even if there are ties in sales amounts
    SELECT 
        ccs.customer_name,
        ccs.channel_desc,
        ccs.total_sales,
        ct.channel_total_sales,
        ROW_NUMBER() OVER (
            PARTITION BY ccs.channel_desc 
            ORDER BY ccs.total_sales DESC
        ) AS rank
    FROM customer_channel_sales ccs
    JOIN channel_totals ct ON ccs.channel_desc = ct.channel_desc
)
-- step 4: Filter top 5 and calculate sales_percentage KPI
SELECT 
    customer_name,
    channel_desc,
    TO_CHAR(total_sales, 'FM999999990.00') AS total_sales,
    TO_CHAR((total_sales / channel_total_sales * 100), 'FM990.0000') || '%' AS sales_percentage
FROM ranked_customers
WHERE rank <= 5
ORDER BY channel_desc, total_sales DESC;


--Task 2: Photo Category Sales in Asia for 2000 with Crosstab

-- This query creates a crosstab report showing monthly sales for Photo products in Asia for 2000
-- Approach: Use FILTER clause (PostgreSQL's alternative to PIVOT) to create month columns
-- FILTER is chosen over crosstab() extension for better portability and readability

-- This query creates a crosstab report showing QUARTERLY sales for Photo products in Asia for 2000
-- Approach: Use FILTER clause to create quarter columns instead of monthly columns
-- Quarters are calculated based on calendar_quarter_number from the times dimension table

SELECT 
    p.prod_name AS "product_name",
    -- Q1
    -- Using FILTER for conditional aggregation - cleaner than CASE WHEN
    TO_CHAR(
        SUM(s.amount_sold) FILTER (WHERE t.calendar_quarter_number = 1), 
        'FM999999990.00'
    ) AS "q1",
    -- Q2
    TO_CHAR(
        SUM(s.amount_sold) FILTER (WHERE t.calendar_quarter_number = 2), 
        'FM999999990.00'
    ) AS "q2",
    -- Q3
    TO_CHAR(
        SUM(s.amount_sold) FILTER (WHERE t.calendar_quarter_number = 3), 
        'FM999999990.00'
    ) AS "q3",
    -- Q4
    TO_CHAR(
        SUM(s.amount_sold) FILTER (WHERE t.calendar_quarter_number = 4), 
        'FM999999990.00'
    ) AS "q4",
    -- YEAR_SUM is the total sales across all quarters for each product
    -- This serves as our KPI to see overall product performance
    TO_CHAR(SUM(s.amount_sold), 'FM999999990.00') AS "YEAR_SUM"
FROM sh.sales s
JOIN sh.products p ON s.prod_id = p.prod_id
JOIN sh.times t ON s.time_id = t.time_id
JOIN sh.customers cu ON s.cust_id = cu.cust_id
JOIN sh.countries co ON cu.country_id = co.country_id
-- Filter conditions:
-- 1. Only Photo category products
-- 2. Only customers from Asia region
-- 3. Only sales from year 2000
WHERE p.prod_category = 'Photo'
    AND co.country_region = 'Asia'
    AND t.calendar_year = 2000
GROUP BY p.prod_name
-- Order by YEAR_SUM in descending order to show best-performing products first
ORDER BY SUM(s.amount_sold) DESC;

-- Task 3:Count how many years each customer was in top 300
-- This query analyzes customers who were in top 300 WITHIN THEIR CHANNEL for each year (1998, 1999, 2001)
-- Approach: Rank customers separately for each year AND each channel, then find those consistently in top 300
WITH yearly_channel_rankings AS (
    -- step 1: Rank customers separately for each year AND each channel
    -- PARTITION BY both calendar_year and channel_id ensures independent rankings per channel per year
    SELECT 
        cu.cust_id,
        cu.cust_first_name,
        cu.cust_last_name,
        ch.channel_id,
        ch.channel_desc,
        t.calendar_year,
        SUM(s.amount_sold) AS year_channel_sales,
        -- Rank within each channel for each year independently
        DENSE_RANK() OVER (
            PARTITION BY t.calendar_year, ch.channel_id
            ORDER BY SUM(s.amount_sold) DESC
        ) AS channel_year_rank
    FROM sh.sales s
    JOIN sh.customers cu ON s.cust_id = cu.cust_id
    JOIN sh.channels ch ON s.channel_id = ch.channel_id
    JOIN sh.times t ON s.time_id = t.time_id
    WHERE t.calendar_year IN (1998, 1999, 2001)
    GROUP BY cu.cust_id, cu.cust_first_name, cu.cust_last_name, ch.channel_id, ch.channel_desc, t.calendar_year
),
top_300_per_channel_year AS (
    -- step 2: Filter to get only top 300 customers per channel per year
    SELECT 
        cust_id,
        cust_first_name,
        cust_last_name,
        channel_id,
        channel_desc,
        calendar_year
    FROM yearly_channel_rankings
    WHERE channel_year_rank <= 300
),
consistent_top_customers_by_channel AS (
    -- step 3: Find customers who appear in top 300 for ALL three years WITHIN THE SAME CHANNEL
    -- HAVING COUNT(DISTINCT calendar_year) = 3 ensures they were top 300 in that channel for all 3 years
    SELECT 
        cust_id,
        cust_first_name,
        cust_last_name,
        channel_id,
        channel_desc
    FROM top_300_per_channel_year
    GROUP BY cust_id, cust_first_name, cust_last_name, channel_id, channel_desc
    HAVING COUNT(DISTINCT calendar_year) = 3
),
channel_sales AS (
    -- step 4: Calculate total sales for these customers on their qualifying channel
    -- Important: Only include sales from the specified years and the specific channel
    SELECT 
        ctc.cust_id,
        ctc.cust_first_name,
        ctc.cust_last_name,
        ctc.channel_desc,
        SUM(s.amount_sold) AS channel_total_sales
    FROM sh.sales s
    JOIN consistent_top_customers_by_channel ctc ON s.cust_id = ctc.cust_id AND s.channel_id = ctc.channel_id
    JOIN sh.times t ON s.time_id = t.time_id
    -- Only count sales from the three specified years on the qualifying channel
    WHERE t.calendar_year IN (1998, 1999, 2001)
    GROUP BY ctc.cust_id, ctc.cust_first_name, ctc.cust_last_name, ctc.channel_desc
)
-- step 5: Present final results with proper formatting
SELECT 
 	channel_desc,
    cust_id AS customer_id,
    cust_first_name AS first_name,
    cust_last_name AS last_name,
    TO_CHAR(channel_total_sales, 'FM999999990.00') AS amount_sold
FROM channel_sales
-- Order by channel and then by sales amount within each channel
ORDER BY channel_desc, channel_total_sales DESC;


-- Task 4:This query generates a monthly sales report for Q1 2000 in Europe and Americas
-- Approach: Aggregate sales by month and product category with regional filtering
-- This query generates a sales report for Q1 2000 with separate columns for Europe and Americas
-- Approach: Use FILTER clause (conditional aggregation) to separate regional sales into columns
SELECT 
    -- Use calendar_month_name for clear month identification
    t.calendar_month_name AS month,
    p.prod_category,
    -- Americas sales in separate column
    -- FILTER clause allows conditional aggregation without CASE WHEN
    TO_CHAR(
        SUM(s.amount_sold) FILTER (WHERE co.country_region = 'Americas'), 
        'FM999999990.00'
    ) AS americas_sales,
    -- Europe sales in separate column
    TO_CHAR(
        SUM(s.amount_sold) FILTER (WHERE co.country_region = 'Europe'), 
        'FM999999990.00'
    ) AS europe_sales,
    TO_CHAR(
        SUM(s.amount_sold), 
        'FM999999990.00'
    ) AS total_sales
FROM sh.sales s
JOIN sh.products p ON s.prod_id = p.prod_id
JOIN sh.times t ON s.time_id = t.time_id
JOIN sh.customers cu ON s.cust_id = cu.cust_id
JOIN sh.countries co ON cu.country_id = co.country_id
-- Filter for Q1 2000 and specified regions
WHERE t.calendar_year = 2000
    AND t.calendar_month_number IN (1, 2, 3)
    AND co.country_region IN ('Europe', 'Americas')
GROUP BY t.calendar_month_name, t.calendar_month_number, p.prod_category
ORDER BY t.calendar_month_number, p.prod_category;

