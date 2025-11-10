-- DVD Rental Database Setup Script
-- This script is rerunnable and uses constructions to avoid duplicates
-- I added COMMIT after every transaction in case auto-commit is not on


-- ============================================================================
-- TASK 1: Add favorite movies to the film table
-- ============================================================================
-- Using INSERT ... SELECT with WHERE NOT EXISTS to prevent duplicates
-- Chosen movies: Kill Bill: Vol. 1, Inglourious Basterds, Kill Bill: Vol. 2
-- 
-- RENTAL RATES AND DURATIONS:
-- Movie 1: rental_rate = 4.99,  rental_duration = 7 days (1 week)
-- Movie 2: rental_rate = 9.99,  rental_duration = 14 days (2 weeks)
-- Movie 3: rental_rate = 19.99, rental_duration = 21 days (3 weeks)

-- Movie 1: Kill Bill: Vol. 1
-- Rental: $4.99 for 1 week (7 days)
INSERT INTO public.film (
    title, description, release_year, language_id, 
    rental_duration, rental_rate, length, replacement_cost,
    rating, special_features, last_update
)
SELECT 
    'Kill Bill: Vol. 1',
    'A former assassin seeks revenge on her former boss and associates after they left her for dead.',
    2003,
    1, -- English language_id
    7, -- 1 week = 7 days
    4.99, -- Rental rate for 1 week
    111, -- Runtime in minutes
    19.99,
    'R',
    ARRAY['Trailers', 'Behind the Scenes'],
    CURRENT_DATE
WHERE NOT EXISTS (
    SELECT 1 FROM public.film WHERE title = 'Kill Bill: Vol. 1'
)
RETURNING film_id, title, rental_rate, rental_duration;

COMMIT;

-- Movie 2: Inglourious Basterds
-- Rental: $9.99 for 2 weeks (14 days)
INSERT INTO public.film (
    title, description, release_year, language_id,
    rental_duration, rental_rate, length, replacement_cost,
    rating, special_features, last_update
)
SELECT 
    'Inglourious Basterds',
    'In Nazi-occupied France during World War II, a plan to assassinate Nazi leaders unfolds.',
    2009,
    1, -- English language_id
    14, -- 2 weeks = 14 days
    9.99, -- Rental rate for 2 weeks
    153, -- Runtime in minutes
    24.99,
    'R',
    ARRAY['Trailers', 'Commentaries', 'Deleted Scenes'],
    CURRENT_DATE
WHERE NOT EXISTS (
    SELECT 1 FROM public.film WHERE title = 'Inglourious Basterds'
)
RETURNING film_id, title, rental_rate, rental_duration;

COMMIT;

-- Movie 3: Kill Bill: Vol. 2
-- Rental: $19.99 for 3 weeks (21 days)
INSERT INTO public.film (
    title, description, release_year, language_id,
    rental_duration, rental_rate, length, replacement_cost,
    rating, special_features, last_update
)
SELECT 
    'Kill Bill: Vol. 2',
    'The Bride continues her quest for vengeance against her former boss and his remaining associates.',
    2004,
    1, -- English language_id
    21, -- 3 weeks = 21 days
    19.99, -- Rental rate for 3 weeks
    137, -- Runtime in minutes
    29.99,
    'R',
    ARRAY['Trailers', 'Behind the Scenes', 'Commentaries'],
    CURRENT_DATE
WHERE NOT EXISTS (
    SELECT 1 FROM public.film WHERE title = 'Kill Bill: Vol. 2'
)
RETURNING film_id, title, rental_rate, rental_duration;

COMMIT;

-- ============================================================================
-- TASK 2: Add actors to the actor table
-- ============================================================================
-- Adding leading actors from the three movies
-- Using INSERT ... SELECT to avoid duplicates

-- Actors from Kill Bill: Vol. 1
INSERT INTO public.actor (first_name, last_name, last_update)
SELECT 'Uma', 'Thurman', CURRENT_DATE
WHERE NOT EXISTS (
    SELECT 1 FROM public.actor WHERE first_name = 'Uma' AND last_name = 'Thurman'
)
RETURNING actor_id, first_name, last_name;

COMMIT;

INSERT INTO public.actor (first_name, last_name, last_update)
SELECT 'Lucy', 'Liu', CURRENT_DATE
WHERE NOT EXISTS (
    SELECT 1 FROM public.actor WHERE first_name = 'Lucy' AND last_name = 'Liu'
)
RETURNING actor_id, first_name, last_name;

COMMIT;

-- Actors from Inglourious Basterds
INSERT INTO public.actor (first_name, last_name, last_update)
SELECT 'Brad', 'Pitt', CURRENT_DATE
WHERE NOT EXISTS (
    SELECT 1 FROM public.actor WHERE first_name = 'Brad' AND last_name = 'Pitt'
)
RETURNING actor_id, first_name, last_name;

COMMIT;

INSERT INTO public.actor (first_name, last_name, last_update)
SELECT 'Christoph', 'Waltz', CURRENT_DATE
WHERE NOT EXISTS (
    SELECT 1 FROM public.actor WHERE first_name = 'Christoph' AND last_name = 'Waltz'
)
RETURNING actor_id, first_name, last_name;

COMMIT;

-- Actors from Kill Bill: Vol. 2
INSERT INTO public.actor (first_name, last_name, last_update)
SELECT 'David', 'Carradine', CURRENT_DATE
WHERE NOT EXISTS (
    SELECT 1 FROM public.actor WHERE first_name = 'David' AND last_name = 'Carradine'
)
RETURNING actor_id, first_name, last_name;

COMMIT;

INSERT INTO public.actor (first_name, last_name, last_update)
SELECT 'Michael', 'Madsen', CURRENT_DATE
WHERE NOT EXISTS (
    SELECT 1 FROM public.actor WHERE first_name = 'Michael' AND last_name = 'Madsen'
)
RETURNING actor_id, first_name, last_name;

COMMIT;

-- ============================================================================
-- TASK 3: Link actors to films in film_actor table
-- ============================================================================
-- Using INSERT ... SELECT with subqueries to get IDs dynamically

-- Kill Bill: Vol. 1 - Uma Thurman
INSERT INTO public.film_actor (actor_id, film_id, last_update)
SELECT a.actor_id, f.film_id, CURRENT_DATE
FROM public.actor a
CROSS JOIN public.film f
WHERE a.first_name = 'Uma' AND a.last_name = 'Thurman'
  AND f.title = 'Kill Bill: Vol. 1'
  AND NOT EXISTS (
      SELECT 1 FROM public.film_actor fa
      WHERE fa.actor_id = a.actor_id AND fa.film_id = f.film_id
  )
RETURNING actor_id, film_id;

COMMIT;

-- Kill Bill: Vol. 1 - Lucy Liu
INSERT INTO public.film_actor (actor_id, film_id, last_update)
SELECT a.actor_id, f.film_id, CURRENT_DATE
FROM public.actor a
CROSS JOIN public.film f
WHERE a.first_name = 'Lucy' AND a.last_name = 'Liu'
  AND f.title = 'Kill Bill: Vol. 1'
  AND NOT EXISTS (
      SELECT 1 FROM public.film_actor fa
      WHERE fa.actor_id = a.actor_id AND fa.film_id = f.film_id
  )
RETURNING actor_id, film_id;

COMMIT;

-- Inglourious Basterds - Brad Pitt
INSERT INTO public.film_actor (actor_id, film_id, last_update)
SELECT a.actor_id, f.film_id, CURRENT_DATE
FROM public.actor a
CROSS JOIN public.film f
WHERE a.first_name = 'Brad' AND a.last_name = 'Pitt'
  AND f.title = 'Inglourious Basterds'
  AND NOT EXISTS (
      SELECT 1 FROM public.film_actor fa
      WHERE fa.actor_id = a.actor_id AND fa.film_id = f.film_id
  )
RETURNING actor_id, film_id;

COMMIT;

-- Inglourious Basterds - Christoph Waltz
INSERT INTO public.film_actor (actor_id, film_id, last_update)
SELECT a.actor_id, f.film_id, CURRENT_DATE
FROM public.actor a
CROSS JOIN public.film f
WHERE a.first_name = 'Christoph' AND a.last_name = 'Waltz'
  AND f.title = 'Inglourious Basterds'
  AND NOT EXISTS (
      SELECT 1 FROM public.film_actor fa
      WHERE fa.actor_id = a.actor_id AND fa.film_id = f.film_id
  )
RETURNING actor_id, film_id;

COMMIT;

-- Kill Bill: Vol. 2 - Uma Thurman (also in Vol. 2)
INSERT INTO public.film_actor (actor_id, film_id, last_update)
SELECT a.actor_id, f.film_id, CURRENT_DATE
FROM public.actor a
CROSS JOIN public.film f
WHERE a.first_name = 'Uma' AND a.last_name = 'Thurman'
  AND f.title = 'Kill Bill: Vol. 2'
  AND NOT EXISTS (
      SELECT 1 FROM public.film_actor fa
      WHERE fa.actor_id = a.actor_id AND fa.film_id = f.film_id
  )
RETURNING actor_id, film_id;

COMMIT;

-- Kill Bill: Vol. 2 - David Carradine
INSERT INTO public.film_actor (actor_id, film_id, last_update)
SELECT a.actor_id, f.film_id, CURRENT_DATE
FROM public.actor a
CROSS JOIN public.film f
WHERE a.first_name = 'David' AND a.last_name = 'Carradine'
  AND f.title = 'Kill Bill: Vol. 2'
  AND NOT EXISTS (
      SELECT 1 FROM public.film_actor fa
      WHERE fa.actor_id = a.actor_id AND fa.film_id = f.film_id
  )
RETURNING actor_id, film_id;

COMMIT;

-- Kill Bill: Vol. 2 - Michael Madsen
INSERT INTO public.film_actor (actor_id, film_id, last_update)
SELECT a.actor_id, f.film_id, CURRENT_DATE
FROM public.actor a
CROSS JOIN public.film f
WHERE a.first_name = 'Michael' AND a.last_name = 'Madsen'
  AND f.title = 'Kill Bill: Vol. 2'
  AND NOT EXISTS (
      SELECT 1 FROM public.film_actor fa
      WHERE fa.actor_id = a.actor_id AND fa.film_id = f.film_id
  )
RETURNING actor_id, film_id;

COMMIT;

-- ============================================================================
-- TASK 4: Add movies to store inventory
-- ============================================================================
-- Adding copies to store 1 (you can change store_id as needed)
-- Using INSERT ... SELECT to avoid hardcoding IDs

-- Add 2 copies of Kill Bill: Vol. 1 to store 1
INSERT INTO public.inventory (film_id, store_id, last_update)
SELECT f.film_id, 1, CURRENT_DATE
FROM public.film f
WHERE f.title = 'Kill Bill: Vol. 1'
  AND (SELECT COUNT(*) FROM public.inventory i WHERE i.film_id = f.film_id AND i.store_id = 1) < 2
LIMIT 2
RETURNING inventory_id, film_id, store_id;

COMMIT;

-- Add 2 copies of Inglourious Basterds to store 1
INSERT INTO public.inventory (film_id, store_id, last_update)
SELECT f.film_id, 1, CURRENT_DATE
FROM public.film f
WHERE f.title = 'Inglourious Basterds'
  AND (SELECT COUNT(*) FROM public.inventory i WHERE i.film_id = f.film_id AND i.store_id = 1) < 2
LIMIT 2
RETURNING inventory_id, film_id, store_id;

COMMIT;

-- Add 2 copies of Kill Bill: Vol. 2 to store 1
INSERT INTO public.inventory (film_id, store_id, last_update)
SELECT f.film_id, 1, CURRENT_DATE
FROM public.film f
WHERE f.title = 'Kill Bill: Vol. 2'
  AND (SELECT COUNT(*) FROM public.inventory i WHERE i.film_id = f.film_id AND i.store_id = 1) < 2
LIMIT 2
RETURNING inventory_id, film_id, store_id;

COMMIT;

-- ============================================================================
-- TASK 5: Update existing customer with personal data
-- ============================================================================
-- Find a customer with at least 43 rentals and 43 payments
-- IMPORTANT: Check first with SELECT before updating!

-- Step 1: Verify customer to update
SELECT c.customer_id, c.first_name, c.last_name,
       COUNT(DISTINCT r.rental_id) as rental_count,
       COUNT(DISTINCT p.payment_id) as payment_count
FROM public.customer c
LEFT JOIN public.rental r ON c.customer_id = r.customer_id
LEFT JOIN public.payment p ON c.customer_id = p.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name
HAVING COUNT(DISTINCT r.rental_id) >= 43 AND COUNT(DISTINCT p.payment_id) >= 43
ORDER BY rental_count DESC
LIMIT 1;

-- Step 2: Update customer with personal data
-- Using a CTE to find the customer dynamically

UPDATE public.customer
SET 
    first_name = 'Sona', -- REPLACE WITH YOUR NAME
    last_name = 'Davtyan',   -- REPLACE WITH YOUR NAME
    email = 'davtyansona00@gmail.com', -- REPLACE WITH YOUR EMAIL
    address_id = (SELECT address_id FROM public.address LIMIT 1), -- Using existing address
    last_update = CURRENT_DATE
WHERE customer_id = (
    SELECT c.customer_id
    FROM public.customer c
    LEFT JOIN public.rental r ON c.customer_id = r.customer_id
    LEFT JOIN public.payment p ON c.customer_id = p.customer_id
    GROUP BY c.customer_id
    HAVING COUNT(DISTINCT r.rental_id) >= 43 AND COUNT(DISTINCT p.payment_id) >= 43
    ORDER BY COUNT(DISTINCT r.rental_id) DESC
    LIMIT 1
)
RETURNING customer_id, first_name, last_name, email;

COMMIT;

-- ============================================================================
-- TASK 6: Remove rental and payment records for the updated customer
-- ============================================================================
-- IMPORTANT: Verify with SELECT before deleting!

-- Step 1: Check what will be deleted 
SELECT 'rental' as table_name, COUNT(*) as record_count
FROM public.rental r
WHERE r.customer_id = (
    SELECT customer_id FROM public.customer 
    WHERE first_name = 'Sona' AND last_name = 'Davtyan' 
)
UNION ALL
SELECT 'payment' as table_name, COUNT(*) as record_count
FROM public.payment p
WHERE p.customer_id = (
    SELECT customer_id FROM public.customer 
    WHERE first_name = 'Sona' AND last_name = 'Davtyan' 
);

-- Step 2: Delete payment records first (due to foreign key constraints)
DELETE FROM public.payment
WHERE customer_id = (
    SELECT customer_id FROM public.customer 
    WHERE first_name = 'Sona' AND last_name = 'Davtyan' 
)
RETURNING payment_id, customer_id;

COMMIT;

-- Step 3: Delete rental records
DELETE FROM public.rental
WHERE customer_id = (
    SELECT customer_id FROM public.customer 
    WHERE first_name = 'Sona' AND last_name = 'Davtyan' 
)
RETURNING rental_id, customer_id;

COMMIT;

-- ============================================================================
-- TASK 7: Rent favorite movies and create payment records
-- ============================================================================
-- Note: Using 2017-06-15 as rental_date (first half of 2017 for partition)
-- Renting all three favorite movies

-- Rent Kill Bill: Vol. 1
INSERT INTO public.rental (rental_date, inventory_id, customer_id, return_date, staff_id, last_update)
SELECT 
    '2017-06-15 10:00:00'::timestamp as rental_date,
    i.inventory_id,
    c.customer_id,
    NULL as return_date,
    1 as staff_id, 
    CURRENT_DATE
FROM public.inventory i
CROSS JOIN public.customer c
INNER JOIN public.film f ON i.film_id = f.film_id
WHERE f.title = 'Kill Bill: Vol. 1'
  AND c.first_name = 'Sona' AND c.last_name = 'Davtyan' 
  AND i.store_id = 1
  AND NOT EXISTS (
      SELECT 1 FROM public.rental r
      WHERE r.inventory_id = i.inventory_id 
        AND r.customer_id = c.customer_id
        AND r.rental_date = '2017-06-15 10:00:00'::timestamp
  )
LIMIT 1
RETURNING rental_id, inventory_id, customer_id, rental_date;

COMMIT;

-- Create payment for Kill Bill: Vol. 1 rental
INSERT INTO public.payment (customer_id, staff_id, rental_id, amount, payment_date)
SELECT 
    r.customer_id,
    r.staff_id,
    r.rental_id,
    4.99 as amount,
    '2017-06-15 10:05:00'::timestamp as payment_date
FROM public.rental r
INNER JOIN public.inventory i ON r.inventory_id = i.inventory_id
INNER JOIN public.film f ON i.film_id = f.film_id
INNER JOIN public.customer c ON r.customer_id = c.customer_id
WHERE f.title = 'Kill Bill: Vol. 1'
  AND c.first_name = 'Sona' AND c.last_name = 'Davtyan' 
  AND r.rental_date = '2017-06-15 10:00:00'::timestamp
  AND NOT EXISTS (
      SELECT 1 FROM public.payment p WHERE p.rental_id = r.rental_id
  )
RETURNING payment_id, rental_id, amount;

COMMIT;

-- Rent Inglourious Basterds
INSERT INTO public.rental (rental_date, inventory_id, customer_id, return_date, staff_id, last_update)
SELECT 
    '2017-06-15 11:00:00'::timestamp as rental_date,
    i.inventory_id,
    c.customer_id,
    NULL as return_date,
    1 as staff_id,
    CURRENT_DATE
FROM public.inventory i
CROSS JOIN public.customer c
INNER JOIN public.film f ON i.film_id = f.film_id
WHERE f.title = 'Inglourious Basterds'
  AND c.first_name = 'Sona' AND c.last_name = 'Davtyan' 
  AND i.store_id = 1
  AND NOT EXISTS (
      SELECT 1 FROM public.rental r
      WHERE r.inventory_id = i.inventory_id 
        AND r.customer_id = c.customer_id
        AND r.rental_date = '2017-06-15 11:00:00'::timestamp
  )
LIMIT 1
RETURNING rental_id, inventory_id, customer_id, rental_date;

COMMIT;

-- Create payment for Inglourious Basterds rental
INSERT INTO public.payment (customer_id, staff_id, rental_id, amount, payment_date)
SELECT 
    r.customer_id,
    r.staff_id,
    r.rental_id,
    9.99 as amount,
    '2017-06-15 11:05:00'::timestamp as payment_date
FROM public.rental r
INNER JOIN public.inventory i ON r.inventory_id = i.inventory_id
INNER JOIN public.film f ON i.film_id = f.film_id
INNER JOIN public.customer c ON r.customer_id = c.customer_id
WHERE f.title = 'Inglourious Basterds'
  AND c.first_name = 'Sona' AND c.last_name = 'Davtyan' -- REPLACE WITH YOUR NAME
  AND r.rental_date = '2017-06-15 11:00:00'::timestamp
  AND NOT EXISTS (
      SELECT 1 FROM public.payment p WHERE p.rental_id = r.rental_id
  )
RETURNING payment_id, rental_id, amount;

COMMIT;

-- Rent Kill Bill: Vol. 2
INSERT INTO public.rental (rental_date, inventory_id, customer_id, return_date, staff_id, last_update)
SELECT 
    '2017-06-15 12:00:00'::timestamp as rental_date,
    i.inventory_id,
    c.customer_id,
    NULL as return_date,
    1 as staff_id,
    CURRENT_DATE
FROM public.inventory i
CROSS JOIN public.customer c
INNER JOIN public.film f ON i.film_id = f.film_id
WHERE f.title = 'Kill Bill: Vol. 2'
  AND c.first_name = 'Sona' AND c.last_name = 'Davtyan' 
  AND i.store_id = 1
  AND NOT EXISTS (
      SELECT 1 FROM public.rental r
      WHERE r.inventory_id = i.inventory_id 
        AND r.customer_id = c.customer_id
        AND r.rental_date = '2017-06-15 12:00:00'::timestamp
  )
LIMIT 1
RETURNING rental_id, inventory_id, customer_id, rental_date;

COMMIT;

-- Create payment for Kill Bill: Vol. 2 rental
INSERT INTO public.payment (customer_id, staff_id, rental_id, amount, payment_date)
SELECT 
    r.customer_id,
    r.staff_id,
    r.rental_id,
    19.99 as amount,
    '2017-06-15 12:05:00'::timestamp as payment_date
FROM public.rental r
INNER JOIN public.inventory i ON r.inventory_id = i.inventory_id
INNER JOIN public.film f ON i.film_id = f.film_id
INNER JOIN public.customer c ON r.customer_id = c.customer_id
WHERE f.title = 'Kill Bill: Vol. 2'
  AND c.first_name = 'Sona' AND c.last_name = 'Davtyan' 
  AND r.rental_date = '2017-06-15 12:00:00'::timestamp
  AND NOT EXISTS (
      SELECT 1 FROM public.payment p WHERE p.rental_id = r.rental_id
  )
RETURNING payment_id, rental_id, amount;

COMMIT;

-- ============================================================================
-- VERIFICATION QUERIES
-- ============================================================================
-- We need to run these to verify all tasks were completed successfully

-- Verify films were added
SELECT film_id, title, rental_rate, rental_duration, release_year
FROM public.film
WHERE title IN ('Kill Bill: Vol. 1', 'Inglourious Basterds', 'Kill Bill: Vol. 2');

-- Verify actors were added
SELECT actor_id, first_name, last_name
FROM public.actor
WHERE (first_name = 'Uma' AND last_name = 'Thurman')
   OR (first_name = 'Lucy' AND last_name = 'Liu')
   OR (first_name = 'Brad' AND last_name = 'Pitt')
   OR (first_name = 'Christoph' AND last_name = 'Waltz')
   OR (first_name = 'David' AND last_name = 'Carradine')
   OR (first_name = 'Michael' AND last_name = 'Madsen');

-- Verify film-actor relationships
SELECT f.title, a.first_name, a.last_name
FROM public.film_actor fa
JOIN public.film f ON fa.film_id = f.film_id
JOIN public.actor a ON fa.actor_id = a.actor_id
WHERE f.title IN ('Kill Bill: Vol. 1', 'Inglourious Basterds', 'Kill Bill: Vol. 2')
ORDER BY f.title, a.last_name;

-- Verify inventory
SELECT f.title, COUNT(*) as copy_count, i.store_id
FROM public.inventory i
JOIN public.film f ON i.film_id = f.film_id
WHERE f.title IN ('Kill Bill: Vol. 1', 'Inglourious Basterds', 'Kill Bill: Vol. 2')
GROUP BY f.title, i.store_id;

-- Verify customer update
SELECT customer_id, first_name, last_name, email
FROM public.customer
WHERE first_name = 'Sona' AND last_name = 'Davtyan';

-- Verify rentals
SELECT c.first_name, c.last_name, f.title, r.rental_date, p.amount
FROM public.rental r
JOIN public.customer c ON r.customer_id = c.customer_id
JOIN public.inventory i ON r.inventory_id = i.inventory_id
JOIN public.film f ON i.film_id = f.film_id
JOIN public.payment p ON r.rental_id = p.rental_id
WHERE c.first_name = 'Sona' AND c.last_name = 'Davtyan' -- REPLACE WITH YOUR NAME
  AND f.title IN ('Kill Bill: Vol. 1', 'Inglourious Basterds', 'Kill Bill: Vol. 2')
ORDER BY r.rental_date;


