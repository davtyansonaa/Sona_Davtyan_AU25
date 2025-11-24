
-- Task 1: Create a dynamic view for sales revenue by category for current quarter

-- in case we want to change number of columns shown in our sales_revenue_by_category_qtr view run:

-- DROP VIEW IF EXISTS sales_revenue_by_category_qtr; 

CREATE OR REPLACE VIEW sales_revenue_by_category_qtr AS
SELECT 
    c.name AS category,
    SUM(p.amount) AS total_revenue
FROM 
    payment p
    INNER JOIN rental r ON p.rental_id = r.rental_id
    INNER JOIN inventory i ON r.inventory_id = i.inventory_id
    INNER JOIN film f ON i.film_id = f.film_id
    INNER JOIN film_category fc ON f.film_id = fc.film_id
    INNER JOIN category c ON fc.category_id = c.category_id
WHERE 
    EXTRACT(QUARTER FROM p.payment_date) = EXTRACT(QUARTER FROM CURRENT_DATE)
    AND EXTRACT(YEAR FROM p.payment_date) = EXTRACT(YEAR FROM CURRENT_DATE)
GROUP BY 
    c.name
HAVING 
    SUM(p.amount) > 0
ORDER BY 
    total_revenue DESC;

-- to test the view run:
-- SELECT * FROM sales_revenue_by_category_qtr;


-- Task 2: Create query language function with quarter/year parameter

CREATE OR REPLACE FUNCTION get_sales_revenue_by_category_qtr(
    p_quarter_year TEXT
)
RETURNS TABLE(category VARCHAR, total_revenue NUMERIC) 
LANGUAGE SQL
AS $$
    SELECT 
        c.name AS category,
        SUM(p.amount) AS total_revenue
    FROM 
        payment p
        INNER JOIN rental r ON p.rental_id = r.rental_id
        INNER JOIN inventory i ON r.inventory_id = i.inventory_id
        INNER JOIN film f ON i.film_id = f.film_id
        INNER JOIN film_category fc ON f.film_id = fc.film_id
        INNER JOIN category c ON fc.category_id = c.category_id
    WHERE 
        TO_CHAR(p.payment_date, 'Q-YYYY') = p_quarter_year
    GROUP BY 
        c.name
    HAVING 
        SUM(p.amount) > 0
    ORDER BY 
        total_revenue DESC;
$$;

-- to test the function (example with Q1-2007 format)
-- SELECT * FROM get_sales_revenue_by_category_qtr('1-2007');


-- Task 3: Create function to find most popular film by country

CREATE OR REPLACE FUNCTION core.most_popular_films_by_countries(
    p_countries TEXT[]
)
RETURNS TABLE(
    country VARCHAR,
    film_title VARCHAR,
    rating MPAA_RATING,
    language VARCHAR,
    length SMALLINT,
    release_year YEAR
) 
LANGUAGE plpgsql
AS $$
BEGIN
    -- Validate input
    IF p_countries IS NULL OR array_length(p_countries, 1) IS NULL THEN
        RAISE EXCEPTION 'Country array cannot be null or empty';
    END IF;

    RETURN QUERY
    WITH rental_counts AS (
        SELECT 
            co.country,
            f.film_id,
            f.title AS film_title,
            f.rating,
            l.name AS language,
            f.length,
            f.release_year,
            COUNT(r.rental_id) AS rental_count,
            ROW_NUMBER() OVER (PARTITION BY co.country ORDER BY COUNT(r.rental_id) DESC) AS rn
        FROM 
            country co
            INNER JOIN city ci ON co.country_id = ci.country_id
            INNER JOIN address a ON ci.city_id = a.city_id
            INNER JOIN customer cust ON a.address_id = cust.address_id
            INNER JOIN rental r ON cust.customer_id = r.customer_id
            INNER JOIN inventory inv ON r.inventory_id = inv.inventory_id
            INNER JOIN film f ON inv.film_id = f.film_id
            INNER JOIN language l ON f.language_id = l.language_id
        WHERE 
            co.country = ANY(p_countries)
        GROUP BY 
            co.country, f.film_id, f.title, f.rating, l.name, f.length, f.release_year
    )
    SELECT 
        rc.country,
        rc.film_title,
        rc.rating,
        rc.language,
        rc.length,
        rc.release_year
    FROM 
        rental_counts rc
    WHERE 
        rc.rn = 1
    ORDER BY 
        rc.country;
    
    -- Check if any results were returned
    IF NOT FOUND THEN
        RAISE NOTICE 'No rental data found for the specified countries';
    END IF;
END;
$$;

-- to test the function
-- SELECT * FROM core.most_popular_films_by_countries(ARRAY['Afghanistan','Brazil','United States']);


-- Task 4: Create function to find films in stock by partial title match

CREATE OR REPLACE FUNCTION core.films_in_stock_by_title(
    p_title_pattern TEXT
)
RETURNS TABLE(
    row_num BIGINT,
    film_title VARCHAR,
    language_name VARCHAR,
    customer_name TEXT,
    rental_date TIMESTAMP
) 
LANGUAGE plpgsql
AS $$
DECLARE
    v_result_count INTEGER;
BEGIN
    -- Validate input
    IF p_title_pattern IS NULL OR p_title_pattern = '' THEN
        RAISE EXCEPTION 'Title pattern cannot be null or empty';
    END IF;

    -- Ensure pattern has wildcards
    IF p_title_pattern NOT LIKE '%\%%' ESCAPE '\' THEN
        RAISE NOTICE 'Pattern should include wildcards (example: ''%%love%%'')';
    END IF;

    RETURN QUERY
    WITH film_rentals AS (
        SELECT 
            f.title AS film_title,
            l.name AS language_name,
            CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
            r.rental_date,
            r.return_date
        FROM 
            film f
            INNER JOIN language l ON f.language_id = l.language_id
            INNER JOIN inventory i ON f.film_id = i.film_id
            LEFT JOIN rental r ON i.inventory_id = r.inventory_id
            LEFT JOIN customer c ON r.customer_id = c.customer_id
        WHERE 
            f.title ILIKE p_title_pattern
            AND (r.return_date IS NOT NULL OR r.rental_id IS NULL)
    )
    SELECT 
        ROW_NUMBER() OVER (ORDER BY fr.film_title, fr.rental_date DESC) AS row_num,
        fr.film_title,
        fr.language_name,
        fr.customer_name,
        fr.rental_date
    FROM 
        film_rentals fr
    ORDER BY 
        fr.film_title, fr.rental_date DESC;

    -- Get the count of results
    GET DIAGNOSTICS v_result_count = ROW_COUNT;
    
    IF v_result_count = 0 THEN
        RAISE NOTICE 'No films found in stock matching pattern: %', p_title_pattern;
    END IF;
END;
$$;

-- Test the function
-- SELECT * FROM core.films_in_stock_by_title('%love%');


-- ============================================================================
-- Task 5: Create procedure to insert new movie with validation
-- ============================================================================

CREATE OR REPLACE FUNCTION core.new_movie(
    p_title VARCHAR,
    p_release_year INTEGER DEFAULT NULL,
    p_language VARCHAR DEFAULT 'Klingon'
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_new_film_id INTEGER;
    v_language_id INTEGER;
    v_final_release_year INTEGER;
    v_film_exists INTEGER;
BEGIN
    -- Validate title
    IF p_title IS NULL OR TRIM(p_title) = '' THEN
        RAISE EXCEPTION 'Movie title cannot be null or empty';
    END IF;

    -- Set release year to current year if not provided
    v_final_release_year := COALESCE(p_release_year, EXTRACT(YEAR FROM CURRENT_DATE)::INTEGER);

    -- Validate release year
    IF v_final_release_year < 1800 OR v_final_release_year > EXTRACT(YEAR FROM CURRENT_DATE) + 10 THEN
        RAISE EXCEPTION 'Invalid release year: %. Must be between 1800 and %', 
            v_final_release_year, EXTRACT(YEAR FROM CURRENT_DATE) + 10;
    END IF;

    -- Check if language exists
    SELECT language_id INTO v_language_id
    FROM language
    WHERE name = p_language;

    IF v_language_id IS NULL THEN
        RAISE EXCEPTION 'Language "%" does not exist in the language table', p_language;
    END IF;

    -- Check for duplicate title and year
    SELECT COUNT(*) INTO v_film_exists
    FROM film
    WHERE title = p_title AND release_year = v_final_release_year;

    IF v_film_exists > 0 THEN
        RAISE EXCEPTION 'A film with title "%" and release year % already exists', p_title, v_final_release_year;
    END IF;

    -- Generate new film ID
    SELECT COALESCE(MAX(film_id), 0) + 1 INTO v_new_film_id
    FROM film;

    -- Insert the new film
    INSERT INTO film (
        film_id,
        title,
        release_year,
        language_id,
        rental_duration,
        rental_rate,
        replacement_cost,
        last_update
    ) VALUES (
        v_new_film_id,
        p_title,
        v_final_release_year,
        v_language_id,
        3,  -- rental duration: 3 days
        4.99,  -- rental rate
        19.99,  -- replacement cost
        CURRENT_TIMESTAMP
    );

    RAISE NOTICE 'Successfully created film "%" with ID %', p_title, v_new_film_id;
    
    RETURN v_new_film_id;

EXCEPTION
    WHEN OTHERS THEN
        RAISE EXCEPTION 'Error creating new movie: %', SQLERRM;
END;
$$;

-- Test the function with default parameters
-- SELECT core.new_movie('The Adventure Begins');

-- Test with custom year and language
-- SELECT core.new_movie('Epic Journey', 2023, 'English');

-- Test error handling (duplicate)
-- SELECT core.new_movie('The Adventure Begins');  -- Should raise exception

-- Test error handling (invalid language)
-- SELECT core.new_movie('Another Film', 2024, 'Elvish');  -- Should raise exception

