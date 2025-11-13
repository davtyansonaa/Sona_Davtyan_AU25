-- Task 1.1: Retrieve animation movies released between 2017 and 2019 with rental rate > 1, sorted alphabetically
-- Business Logic: Filter films by Animation category, release year range (2017-2019), and rental_rate > 1

-- Solution 1:CTE
WITH animation_films AS (
    SELECT 
        f.film_id,
        f.title,
        f.release_year,
        f.rental_rate,
        f.rating,
        c.name AS category_name
    FROM 
        public.film f
        INNER JOIN public.film_category fc ON f.film_id = fc.film_id
        INNER JOIN public.category c ON fc.category_id = c.category_id
    WHERE 
        c.name = 'Animation'
        AND f.release_year BETWEEN 2017 AND 2019
        AND f.rental_rate > 1
)
SELECT 
    film_id,
    title,
    release_year,
    rental_rate,
    rating,
    category_name
FROM 
    animation_films
ORDER BY 
    title;

/*
 * Advantages:
 Clearest to read with the animation filtering logic separated
 easy to debug by testing the CTE independently.
 
 * Disadvantages: 
 Too complecating for this simple filtering task; 
*/


--Solution:2 Subquery

SELECT 
    f.film_id,
    f.title,
    f.release_year,
    f.rental_rate,
    f.rating,
    'Animation' AS category_name
FROM 
    public.film f
WHERE 
    f.film_id IN (
        SELECT fc.film_id
        FROM public.film_category fc
        INNER JOIN public.category c ON fc.category_id = c.category_id
        WHERE c.name = 'Animation'
    )
    AND f.release_year BETWEEN 2017 AND 2019
    AND f.rental_rate > 1
ORDER BY 
    f.title;
/*
 * Advantages: 
 Isolates the category lookup logic cleanly,
 works well when you only need to check if film_id exists in Animation category.
 
 * Disadvantages: The IN clause with subquery can be slower than a direct join; 
 less readable because you have to jump to the subquery to understand the filtering logic.
 */

--Solution 3: JOIN

SELECT 
    f.film_id,
    f.title,
    f.release_year,
    f.rental_rate,
    f.rating,
    c.name AS category_name
FROM 
    public.film f
    INNER JOIN public.film_category fc ON f.film_id = fc.film_id
    INNER JOIN public.category c ON fc.category_id = c.category_id
WHERE 
    c.name = 'Animation'
    AND f.release_year BETWEEN 2017 AND 2019
    AND f.rental_rate > 1
ORDER BY 
    f.title;

/*
 * Advantages: 
 best performance with minimal resource usage
 
 * Disadvantages:
 All three tables must be joined even though we only need one column from category table
 If film_category or category tables are large, 
 this could be less efficient than the subquerymost direct and efficient path to get the data 
 */

-- Task 1.2: Calculate revenue earned by each rental store after March 2017 (since April)
-- Business Logic: Sum payment amounts per store for payments dated April 2017 onwards; combine address and address2 into one column


-- Solution 1:CTE

WITH store_revenue_data AS (
    SELECT 
        s.store_id,
        a.address,
        a.address2,
        p.amount,
        p.payment_date
    FROM 
        public.store s
        INNER JOIN public.address a ON s.address_id = a.address_id
        INNER JOIN public.inventory i ON s.store_id = i.store_id
        INNER JOIN public.rental r ON i.inventory_id = r.inventory_id
        INNER JOIN public.payment p ON r.rental_id = p.rental_id
    WHERE 
        p.payment_date >= '2017-04-01'
)
SELECT 
    CONCAT(address, COALESCE(', ' || address2, '')) AS full_address,
    SUM(amount) AS revenue
FROM 
    store_revenue_data
GROUP BY 
	store_id,
    address,
    address2
ORDER BY 
    revenue DESC;

/*
 * Advantages: 
 Excellent readability with clear separation of data gathering and aggregation logic; 
 easy to debug by querying the CTE directly to verify intermediate results; 
 simple to add additional filters or columns later
 
 * Disadvantages:
 Creates intermediate result set with all payment records before aggregation which uses more memory; 
 adds complexity with the CTE structure when a direct approach would be simpler; 
 may be slightly slower due to CTE materialization overhead;
 */


--Solution:2 Subquery

SELECT 
    CONCAT(a.address, COALESCE(', ' || a.address2, '')) AS full_address,
    (
        SELECT SUM(p.amount)
        FROM public.inventory i
        INNER JOIN public.rental r ON i.inventory_id = r.inventory_id
        INNER JOIN public.payment p ON r.rental_id = p.rental_id
        WHERE i.store_id = s.store_id
            AND p.payment_date >= '2017-04-01'
    ) AS revenue
FROM 
    public.store s
    INNER JOIN public.address a ON s.address_id = a.address_id
ORDER BY 
    revenue DESC;
/*
 * Advantages: 
Clean separation between store/address data and revenue calculation; 
each store's revenue is calculated independently which can be easier to understand; 
guarantees one row per store even if no revenue exists
 * Disadvantages: 
 Correlated subquery executes once per store which is inefficient;
 poor performance as it requires multiple passes through payment data; 
 significantly slower than JOIN approach especially with many stores; 
 much higher resource usage due to repeated subquery execution.
 */

--Solution 3: JOIN


SELECT 
    CONCAT(a.address, COALESCE(', ' || a.address2, '')) AS full_address,
    SUM(p.amount) AS revenue
FROM 
    public.store s
    INNER JOIN public.address a ON s.address_id = a.address_id
    INNER JOIN public.inventory i ON s.store_id = i.store_id
    INNER JOIN public.rental r ON i.inventory_id = r.inventory_id
    INNER JOIN public.payment p ON r.rental_id = p.rental_id
WHERE 
    p.payment_date >= '2017-04-01'
GROUP BY 
    s.store_id,
    a.address,
    a.address2
ORDER BY 
    revenue DESC;

/*
 * Advantages: 
Best performance with single-pass through all tables; most efficient resource usage with proper indexes; 
straightforward and follows standard SQL aggregation patterns;
easiest for query optimizer to optimize; 
cleanest and most maintainable code for this type of reporting query.
 * Disadvantages: 
Multiple joins can look complex at first glance; 
if a store has no rentals after March 2017, it won't appear in results (INNER JOIN behavior); 
need to include store_id in GROUP BY even though it's not displayed to ensure correct grouping when addresses might theoretically be duplicated.
 */

-- Task 1.3: Show top-5 actors by number of movies released after 2015
-- Business Logic: Count films per actor where release_year > 2015, return top 5 actors sorted by film count descending
-- Fixed: Using FETCH FIRST 5 ROWS WITH TIES instead of LIMIT to handle ties properly


-- Solution 1: CTE
WITH actor_movie_counts AS (
    SELECT 
        a.actor_id,
        a.first_name,
        a.last_name,
        COUNT(f.film_id) AS number_of_movies
    FROM 
        public.actor a
        INNER JOIN public.film_actor fa ON a.actor_id = fa.actor_id
        INNER JOIN public.film f ON fa.film_id = f.film_id
    WHERE 
        f.release_year > 2015
    GROUP BY 
        a.actor_id,
        a.first_name,
        a.last_name
)
SELECT 
    first_name,
    last_name,
    number_of_movies
FROM 
    actor_movie_counts
ORDER BY 
    number_of_movies DESC
FETCH FIRST 5 ROWS WITH TIES;

/*
 * Advantages: 
 Very clear two-step logic showing aggregation first, then selection of top 5; 
 good readability with named intermediate result; 
 easy to modify if you want to change the limit or add additional filtering;
 handles ties properly with FETCH WITH TIES
 
 * Disadvantages: 
 Creates intermediate result set for all actors with their counts even though we only need top 5; 
 unnecessary complexity for a straightforward GROUP BY with LIMIT; 
 slightly more memory usage due to materializing all actor counts; 
 */


-- Solution 2: Subquery 
SELECT 
    first_name,
    last_name,
    number_of_movies
FROM (
    SELECT 
        a.first_name,
        a.last_name,
        COUNT(f.film_id) AS number_of_movies
    FROM 
        public.actor a
        INNER JOIN public.film_actor fa ON a.actor_id = fa.actor_id
        INNER JOIN public.film f ON fa.film_id = f.film_id
    WHERE 
        f.release_year > 2015
    GROUP BY 
        a.actor_id,
        a.first_name,
        a.last_name
) AS actor_counts
ORDER BY 
    number_of_movies DESC
FETCH FIRST 5 ROWS WITH TIES;

/*
 * Advantages: 
 Compact structure that keeps aggregation logic contained; 
 allows sorting and limiting on the outer query which is cleaner; 
 performs well with single execution path;
 handles ties properly with FETCH WITH TIES
 
 * Disadvantages:
 Nested structure makes it slightly harder to read than direct approach; 
 subquery calculates counts for all actors before limiting to top 5 which is inefficient; 
 adds unnecessary layer when the same result can be achieved without subquery; 
 */


-- Solution 3: JOIN
SELECT 
    a.first_name,
    a.last_name,
    COUNT(f.film_id) AS number_of_movies
FROM 
    public.actor a
    INNER JOIN public.film_actor fa ON a.actor_id = fa.actor_id
    INNER JOIN public.film f ON fa.film_id = f.film_id
WHERE 
    f.release_year > 2015
GROUP BY 
    a.actor_id,
    a.first_name,
    a.last_name
ORDER BY 
    number_of_movies DESC
FETCH FIRST 5 ROWS WITH TIES;


/*
 * Advantages: 
 Best performance with single-pass aggregation and immediate limiting; 
 most efficient resource usage since it only processes what's needed; 
 simplest and most readable approach following standard SQL patterns; 
 cleanest code with no unnecessary nesting;
 
 * Disadvantages: 
 All aggregation, filtering, and limiting happens in one query which can be harder to debug if something goes wrong; 
 if you need to reuse the actor counts elsewhere, you'd have to repeat the entire query; 
 mixing WHERE filter, GROUP BY, and LIMIT in one statement can be slightly less clear than separated steps.
 */

-- Task 1.4 : Show number of Drama, Travel, Documentary films per year
-- Business Logic: Count films by category (Drama, Travel, Documentary) grouped by release_year, handle NULL values with COALESCE


-- Solution 1:CTE

WITH film_categories_by_year AS (
    SELECT 
        f.release_year,
        c.name AS category_name,
        f.film_id
    FROM 
        public.film f
        INNER JOIN public.film_category fc ON f.film_id = fc.film_id
        INNER JOIN public.category c ON fc.category_id = c.category_id
    WHERE 
        c.name IN ('Drama', 'Travel', 'Documentary')
)
SELECT 
    release_year,
    COALESCE(SUM(CASE WHEN category_name = 'Drama' THEN 1 ELSE 0 END), 0) AS number_of_drama_movies,
    COALESCE(SUM(CASE WHEN category_name = 'Travel' THEN 1 ELSE 0 END), 0) AS number_of_travel_movies,
    COALESCE(SUM(CASE WHEN category_name = 'Documentary' THEN 1 ELSE 0 END), 0) AS number_of_documentary_movies
FROM 
    film_categories_by_year
GROUP BY 
    release_year
ORDER BY 
    release_year DESC;

/*
 * Advantages: 
 Simple to add more categories later by modifying the CTE filter and adding CASE statements;
 
 * Disadvantages: 
 Creates intermediate result set with all Drama/Travel/Documentary films which uses extra memory; 
 adds unnecessary complexity for what can be done in a single query; 
 CTE materialization overhead may impact performance slightly; 
 overkill for this straightforward conditional aggregation task.
*/

--Solution:2 Subquery

SELECT 
    release_year,
    COALESCE(MAX(CASE WHEN category_name = 'Drama' THEN film_count END), 0) AS number_of_drama_movies,
    COALESCE(MAX(CASE WHEN category_name = 'Travel' THEN film_count END), 0) AS number_of_travel_movies,
    COALESCE(MAX(CASE WHEN category_name = 'Documentary' THEN film_count END), 0) AS number_of_documentary_movies
FROM (
    SELECT 
        f.release_year,
        c.name AS category_name,
        COUNT(f.film_id) AS film_count
    FROM 
        public.film f
        INNER JOIN public.film_category fc ON f.film_id = fc.film_id
        INNER JOIN public.category c ON fc.category_id = c.category_id
    WHERE 
        c.name IN ('Drama', 'Travel', 'Documentary')
    GROUP BY 
        f.release_year,
        c.name
) AS category_counts
GROUP BY 
    release_year
ORDER BY 
    release_year DESC;
/*
 * Advantages: 
 Each category count is independently calculated which makes the logic clear; 
 guaranteed to show all release years even if no films in target categories exist; handles NULL values explicitly with COALESCE.
 * Disadvantages: 
 Extremely inefficient with three correlated subqueries executing for each release year; 
 terrible performance as it scans film_category and category tables three times per year; 
 highest resource usage of all approaches; very repetitive code that's hard to maintain; 
 significantly slower especially with large datasets.
 */

--Solution 3: JOIN

SELECT 
    f.release_year,
    COALESCE(SUM(CASE WHEN c.name = 'Drama' THEN 1 ELSE 0 END), 0) AS number_of_drama_movies,
    COALESCE(SUM(CASE WHEN c.name = 'Travel' THEN 1 ELSE 0 END), 0) AS number_of_travel_movies,
    COALESCE(SUM(CASE WHEN c.name = 'Documentary' THEN 1 ELSE 0 END), 0) AS number_of_documentary_movies
FROM 
    public.film f
    INNER JOIN public.film_category fc ON f.film_id = fc.film_id
    INNER JOIN public.category c ON fc.category_id = c.category_id
WHERE 
    c.name IN ('Drama', 'Travel', 'Documentary')
GROUP BY 
    f.release_year
ORDER BY 
    f.release_year DESC;

/*
 * Advantages: 
 Best performance with single-pass through data using conditional aggregation; 
 most efficient resource usage with proper indexes; 
 clean and concise code using standard SQL pivot pattern; 
 easy to add more categories by adding CASE statements; 
 * Disadvantages: 
 CASE statements within aggregation can be slightly harder to read for beginners; 
 won't show years that have no films in any of the three categories (INNER JOIN filters them out); 
 all three categories must be calculated even if you only need one; 
 mixing conditional logic within aggregation reduces clarity slightly.
 */

-- Task 2.1: Show top 3 employees who generated the most revenue in 2017 with their last store worked
-- Business Logic: Sum payments per staff in 2017, identify last store based on most recent payment_date, return top 3 by revenue
-- Assumptions: Staff works in store where they process payment; last store = store from most recent payment
-- Fixed: Using FETCH FIRST 3 ROWS WITH TIES instead of LIMIT to handle ties properly

-- Solution 1: CTE
WITH employee_revenues AS (
    SELECT 
        s.staff_id,
        s.first_name,
        s.last_name,
        SUM(p.amount) AS total_revenue
    FROM 
        public.staff s
        INNER JOIN public.payment p ON s.staff_id = p.staff_id
    WHERE 
        EXTRACT(YEAR FROM p.payment_date) = 2017
    GROUP BY 
        s.staff_id,
        s.first_name,
        s.last_name
),
employee_last_store AS (
    SELECT DISTINCT ON (p.staff_id)
        p.staff_id,
        i.store_id,
        p.payment_date
    FROM 
        public.payment p
        INNER JOIN public.rental r ON p.rental_id = r.rental_id
        INNER JOIN public.inventory i ON r.inventory_id = i.inventory_id
    WHERE 
        EXTRACT(YEAR FROM p.payment_date) = 2017
    ORDER BY 
        p.staff_id,
        p.payment_date DESC
)
SELECT 
    er.first_name,
    er.last_name,
    els.store_id,
    er.total_revenue
FROM 
    employee_revenues er
    INNER JOIN employee_last_store els ON er.staff_id = els.staff_id
ORDER BY 
    er.total_revenue DESC
FETCH FIRST 3 ROWS WITH TIES;

/*
 * Advantages: 
 Excellent readability with clear separation of revenue calculation and last store identification; 
 each CTE has a single, well-defined purpose making logic easy to follow; 
 great for understanding complex multi-step logic;
 handles ties properly with FETCH WITH TIES
 
 * Disadvantages: 
 Creates two intermediate result sets which uses more memory; 
 adds complexity with multiple CTEs when simpler approaches exist; 
 CTE materialization overhead may slightly impact performance; 
 overkill for what could be done in fewer steps; 
 requires understanding of DISTINCT ON PostgreSQL-specific syntax.
 */


-- Solution 2: Subquery
SELECT 
    s.first_name,
    s.last_name,
    (
        SELECT i.store_id
        FROM public.payment p2
        INNER JOIN public.rental r ON p2.rental_id = r.rental_id
        INNER JOIN public.inventory i ON r.inventory_id = i.inventory_id
        WHERE p2.staff_id = s.staff_id
            AND EXTRACT(YEAR FROM p2.payment_date) = 2017
        ORDER BY p2.payment_date DESC
        LIMIT 1
    ) AS store_id,
    SUM(p.amount) AS total_revenue
FROM 
    public.staff s
    INNER JOIN public.payment p ON s.staff_id = p.staff_id
WHERE 
    EXTRACT(YEAR FROM p.payment_date) = 2017
GROUP BY 
    s.staff_id,
    s.first_name,
    s.last_name
ORDER BY 
    total_revenue DESC
FETCH FIRST 3 ROWS WITH TIES;

/*
 * Advantages: 
 Revenue calculation is straightforward in main query; 
 last store lookup is isolated in correlated subquery; 
 compact structure keeps related logic together; easier to see the main aggregation without CTE overhead;
 handles ties properly with FETCH WITH TIES
 
 * Disadvantages:
 Correlated subquery executes once per employee which is inefficient; 
 poor performance as it scans payment-rental-inventory for each staff member; 
 higher resource usage with repeated subquery execution; subquery joins are hidden inside SELECT making overall query complexity less obvious; 
 harder to debug the last store logic.
 */


-- Solution 3: JOIN
SELECT 
    s.first_name,
    s.last_name,
    last_store.store_id,
    SUM(p.amount) AS total_revenue
FROM 
    public.staff s
    INNER JOIN public.payment p ON s.staff_id = p.staff_id
    INNER JOIN (
        SELECT DISTINCT ON (p2.staff_id)
            p2.staff_id,
            i.store_id
        FROM 
            public.payment p2
            INNER JOIN public.rental r ON p2.rental_id = r.rental_id
            INNER JOIN public.inventory i ON r.inventory_id = i.inventory_id
        WHERE 
            EXTRACT(YEAR FROM p2.payment_date) = 2017
        ORDER BY 
            p2.staff_id,
            p2.payment_date DESC
    ) AS last_store ON s.staff_id = last_store.staff_id
WHERE 
    EXTRACT(YEAR FROM p.payment_date) = 2017
GROUP BY 
    s.staff_id,
    s.first_name,
    s.last_name,
    last_store.store_id
ORDER BY 
    total_revenue DESC
FETCH FIRST 3 ROWS WITH TIES;

/*
 * Advantages: 
 Good balance between performance and readability; 
 last store is pre-calculated once per employee in derived table; 
 single main query execution path; inline subquery makes it clear what data is being joined; 
 efficient with proper indexes;
 handles ties properly with FETCH WITH TIES
 
 * Disadvantages: 
 DISTINCT ON is PostgreSQL-specific syntax; 
 subquery within FROM clause can be harder to read than separate CTE; 
 need to include store_id in GROUP BY even though it's functionally dependent on staff_id; 
 mixing subquery join with aggregation makes the query moderately complex.
*/


-- Task 2.2: Show top 5 most rented movies with expected audience age based on MPA rating system
-- Business Logic: Count rentals per film, map rating to expected minimum age, return top 5 by rental count
-- MPA Ratings: G=0+, PG=5+, PG-13=13+, R=17+, NC-17=18+
-- Fixed: Using FETCH FIRST 5 ROWS WITH TIES instead of LIMIT to handle ties properly

-- Solution 1: CTE
WITH movie_rental_counts AS (
    SELECT 
        f.film_id,
        f.title,
        f.rating,
        COUNT(r.rental_id) AS number_of_rentals
    FROM 
        public.film f
        INNER JOIN public.inventory i ON f.film_id = i.film_id
        INNER JOIN public.rental r ON i.inventory_id = r.inventory_id
    GROUP BY 
        f.film_id,
        f.title,
        f.rating
)
SELECT 
    title,
    number_of_rentals,
    rating,
    CASE 
        WHEN rating = 'G' THEN 0
        WHEN rating = 'PG' THEN 5
        WHEN rating = 'PG-13' THEN 13
        WHEN rating = 'R' THEN 17
        WHEN rating = 'NC-17' THEN 18
        ELSE NULL
    END AS expected_age
FROM 
    movie_rental_counts
ORDER BY 
    number_of_rentals DESC
FETCH FIRST 5 ROWS WITH TIES;

/*
 * Advantages: 
 Clear two-step logic separating rental counting from age mapping; 
 easy to test the rental counts independently before adding age logic;
 handles ties properly with FETCH WITH TIES
 
 * Disadvantages: 
 Unnecessary complexity with CTE for a simple aggregation and CASE statement; 
 creates intermediate result set for all movies when only top 5 are needed.
 */


-- Solution 2: Subquery
SELECT 
    title,
    number_of_rentals,
    rating,
    CASE 
        WHEN rating = 'G' THEN 0
        WHEN rating = 'PG' THEN 5
        WHEN rating = 'PG-13' THEN 13
        WHEN rating = 'R' THEN 17
        WHEN rating = 'NC-17' THEN 18
        ELSE NULL
    END AS expected_age
FROM (
    SELECT 
        f.title,
        f.rating,
        COUNT(r.rental_id) AS number_of_rentals
    FROM 
        public.film f
        INNER JOIN public.inventory i ON f.film_id = i.film_id
        INNER JOIN public.rental r ON i.inventory_id = r.inventory_id
    GROUP BY 
        f.film_id,
        f.title,
        f.rating
) AS top_movies
ORDER BY 
    number_of_rentals DESC
FETCH FIRST 5 ROWS WITH TIES;

/*
 * Advantages: 
 Compact structure with logical flow from aggregation to transformation;
 handles ties properly with FETCH WITH TIES
 
 * Disadvantages: 
 Subquery calculates for all movies before limiting which is less efficient than doing limit in subquery.
 */


-- Solution 3: JOIN
SELECT 
    f.title,
    COUNT(r.rental_id) AS number_of_rentals,
    f.rating,
    CASE 
        WHEN f.rating = 'G' THEN 0
        WHEN f.rating = 'PG' THEN 5
        WHEN f.rating = 'PG-13' THEN 13
        WHEN f.rating = 'R' THEN 17
        WHEN f.rating = 'NC-17' THEN 18
        ELSE NULL
    END AS expected_age
FROM 
    public.film f
    INNER JOIN public.inventory i ON f.film_id = i.film_id
    INNER JOIN public.rental r ON i.inventory_id = r.inventory_id
GROUP BY 
    f.film_id,
    f.title,
    f.rating
ORDER BY 
    number_of_rentals DESC
FETCH FIRST 5 ROWS WITH TIES;

/*
 * Advantages: 
 Best performance with single-pass aggregation; 
 simplest and most readable with all logic in one query;
 handles ties properly with FETCH WITH TIES
 
 * Disadvantages: 
 CASE statement in SELECT can make the query look longer; 
 mixing aggregation with conditional logic in same query.
 */


-- Task 3.V1: Find actors with longest gap between their latest film and current year (2025)
-- Business Logic: Calculate years since last film appearance for each actor, show those with longest inactivity
-- Fixed: Using EXTRACT(YEAR FROM NOW()) instead of hardcoded 2025

-- Solution 1: CTE
WITH actor_last_film AS (
    SELECT 
        a.actor_id,
        a.first_name,
        a.last_name,
        MAX(f.release_year) AS last_film_year
    FROM 
        public.actor a
        INNER JOIN public.film_actor fa ON a.actor_id = fa.actor_id
        INNER JOIN public.film f ON fa.film_id = f.film_id
    GROUP BY 
        a.actor_id,
        a.first_name,
        a.last_name
)
SELECT 
    first_name,
    last_name,
    last_film_year,
    EXTRACT(YEAR FROM NOW()) - last_film_year AS years_since_last_film
FROM 
    actor_last_film
ORDER BY 
    years_since_last_film DESC,
    last_name,
    first_name;

/*
 * Advantages:
 Clear two-step logic showing aggregation first, then calculation;
 easy to modify and understand;
 uses dynamic current year
 
 * Disadvantages:
 Creates intermediate result set when calculation could be done directly;
 adds complexity with CTE for a simple aggregation task.
 */


-- Solution 2: Subquery
SELECT 
    first_name,
    last_name,
    last_film_year,
    EXTRACT(YEAR FROM NOW()) - last_film_year AS years_since_last_film
FROM (
    SELECT 
        a.first_name,
        a.last_name,
        MAX(f.release_year) AS last_film_year
    FROM 
        public.actor a
        INNER JOIN public.film_actor fa ON a.actor_id = fa.actor_id
        INNER JOIN public.film f ON fa.film_id = f.film_id
    GROUP BY 
        a.actor_id,
        a.first_name,
        a.last_name
) AS actor_last_films
ORDER BY 
    years_since_last_film DESC,
    last_name,
    first_name;

/*
 * Advantages: 
 Compact structure with aggregation in subquery and calculation in outer query; 
 efficient single execution path;
 uses dynamic current year
 
 * Disadvantages: 
 Nested structure slightly reduces readability; 
 calculation in outer query separated from data source.
 */


-- Solution 3: JOIN
SELECT 
    a.first_name,
    a.last_name,
    MAX(f.release_year) AS last_film_year,
    EXTRACT(YEAR FROM NOW()) - MAX(f.release_year) AS years_since_last_film
FROM 
    public.actor a
    INNER JOIN public.film_actor fa ON a.actor_id = fa.actor_id
    INNER JOIN public.film f ON fa.film_id = f.film_id
GROUP BY 
    a.actor_id,
    a.first_name,
    a.last_name
ORDER BY 
    years_since_last_film DESC,
    a.last_name,
    a.first_name;

/*
 *Advantages: 
 Best performance with single-pass aggregation and direct calculation; 
 simplest and most readable approach.
 
 * Disadvantages: 
 Calculation mixed with aggregation in SELECT clause; 
 need to repeat MAX(f.release_year) in calculation. 
 */


-- Task 3.V2: Find actors with longest gap between any two consecutive films in their career
-- Business Logic: Calculate all gaps between sequential films per actor, find maximum gap for each actor

-- Solution 1:CTE

WITH actor_films_ordered AS (
    SELECT 
        a.actor_id,
        a.first_name,
        a.last_name,
        f.film_id,
        f.title,
        f.release_year
    FROM 
        public.actor a
        INNER JOIN public.film_actor fa ON a.actor_id = fa.actor_id
        INNER JOIN public.film f ON fa.film_id = f.film_id
),
actor_film_years AS (
    SELECT DISTINCT
        actor_id,
        first_name,
        last_name,
        release_year
    FROM 
        actor_films_ordered
),
years_with_next AS (
    SELECT 
        afy1.actor_id,
        afy1.first_name,
        afy1.last_name,
        afy1.release_year AS current_year,
        MIN(afy2.release_year) AS next_year
    FROM 
        actor_film_years afy1
        LEFT JOIN actor_film_years afy2 
            ON afy1.actor_id = afy2.actor_id 
            AND afy2.release_year > afy1.release_year
    GROUP BY 
        afy1.actor_id,
        afy1.first_name,
        afy1.last_name,
        afy1.release_year
)
SELECT 
    first_name,
    last_name,
    MAX(next_year - current_year) AS max_gap_years,
    MAX(current_year) FILTER (WHERE next_year - current_year = 
        (SELECT MAX(next_year - current_year) 
         FROM years_with_next ywn2 
         WHERE ywn2.actor_id = years_with_next.actor_id)
    ) AS gap_start_year,
    MAX(next_year) FILTER (WHERE next_year - current_year = 
        (SELECT MAX(next_year - current_year) 
         FROM years_with_next ywn2 
         WHERE ywn2.actor_id = years_with_next.actor_id)
    ) AS gap_end_year
FROM 
    years_with_next
WHERE 
    next_year IS NOT NULL
GROUP BY 
    actor_id,
    first_name,
    last_name
ORDER BY 
    max_gap_years DESC,
    last_name ASC,
    first_name ASC;

/* 
 * Advantages: 
 Excellent readability with step-by-step CTEs showing film collection, year extraction, and gap calculation; easy to debug each step.
 
 * Disadvantages: 
 Multiple CTEs create significant overhead and memory usage; complex logic with multiple steps makes it verbose.
 */

--Solution:2 Subquery

SELECT 
    first_name,
    last_name,
    MAX(year_gap) AS max_gap_years
FROM (
    SELECT 
        afy1.actor_id,
        afy1.first_name,
        afy1.last_name,
        afy1.release_year AS current_year,
        MIN(afy2.release_year) - afy1.release_year AS year_gap
    FROM (
        SELECT DISTINCT
            a.actor_id,
            a.first_name,
            a.last_name,
            f.release_year
        FROM 
            public.actor a
            INNER JOIN public.film_actor fa ON a.actor_id = fa.actor_id
            INNER JOIN public.film f ON fa.film_id = f.film_id
    ) AS afy1
    LEFT JOIN (
        SELECT DISTINCT
            a.actor_id,
            f.release_year
        FROM 
            public.actor a
            INNER JOIN public.film_actor fa ON a.actor_id = fa.actor_id
            INNER JOIN public.film f ON fa.film_id = f.film_id
    ) AS afy2 
        ON afy1.actor_id = afy2.actor_id 
        AND afy2.release_year > afy1.release_year
    GROUP BY 
        afy1.actor_id,
        afy1.first_name,
        afy1.last_name,
        afy1.release_year
) AS gaps
WHERE 
    year_gap IS NOT NULL
GROUP BY 
    actor_id,
    first_name,
    last_name
ORDER BY 
    max_gap_years DESC,
    last_name ASC,
    first_name ASC;

/*
 * Advantages: 
 All logic contained in nested subqueries; calculates gaps and finds maximum in structured way.
 * Disadvantages: 
 Deeply nested subqueries make it very hard to read; multiple levels of aggregation reduce clarity significantly.
 */

--Solution 3: JOIN

SELECT 
    a.first_name,
    a.last_name,
    MAX(gap_data.year_gap) AS max_gap_years
FROM 
    public.actor a
    INNER JOIN (
        SELECT DISTINCT
            fa1.actor_id,
            f1.release_year AS current_year,
            MIN(f2.release_year) - f1.release_year AS year_gap
        FROM 
            public.film_actor fa1
            INNER JOIN public.film f1 ON fa1.film_id = f1.film_id
            LEFT JOIN public.film_actor fa2 ON fa1.actor_id = fa2.actor_id
            LEFT JOIN public.film f2 ON fa2.film_id = f2.film_id 
                AND f2.release_year > f1.release_year
        GROUP BY 
            fa1.actor_id,
            f1.release_year
        HAVING 
            MIN(f2.release_year) IS NOT NULL
    ) AS gap_data ON a.actor_id = gap_data.actor_id
GROUP BY 
    a.actor_id,
    a.first_name,
    a.last_name
ORDER BY 
    max_gap_years DESC,
    a.last_name ASC,
    a.first_name ASC;

/*
 * Advantages: 
 Good balance between performance and readability; self-join efficiently finds next film year.
 
 * Disadvantages: 
 Self-join can be conceptually complex; derived table in JOIN still adds nesting level.
 */

