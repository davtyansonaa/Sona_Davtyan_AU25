-- Task 2: Implement Role-Based Authentication Model
-- additionaly i wrote verifications for all the actions

-- 1. Create new user "rentaluser" with connection privileges only
CREATE USER rentaluser WITH PASSWORD 'rentalpassword';
GRANT CONNECT ON DATABASE dvdrental TO rentaluser;

-- Verify user creation
SELECT rolname, rolcanlogin, rolconnlimit 
FROM pg_roles 
WHERE rolname = 'rentaluser';


-- 2. Grant SELECT permission on customer table to rentaluser
GRANT SELECT ON TABLE public.customer TO rentaluser;

-- Verify the permission
SELECT grantee, table_name, privilege_type
FROM information_schema.role_table_grants
WHERE grantee = 'rentaluser' AND table_name = 'customer';

--Set as user 'rentaluser' and try to connect to customers
SET ROLE rentaluser;
SELECT * FROM public.customer;
RESET ROLE;


-- 3. Create group role "rental" and add rentaluser to it
CREATE ROLE rental;
GRANT rental TO rentaluser;
GRANT USAGE ON SEQUENCE rental_rental_id_seq TO rental;

-- Verify group creation and membership
SELECT r.rolname AS member, m.rolname AS member_of
FROM pg_roles r
JOIN pg_auth_members am ON r.oid = am.member
JOIN pg_roles m ON am.roleid = m.oid
WHERE r.rolname = 'rentaluser';
GRANT USAGE ON SEQUENCE rental_rental_id_seq TO rental;
-- 4. Grant INSERT and UPDATE permissions to rental group
GRANT INSERT, UPDATE, SELECT ON TABLE public.rental TO rental;

-- Verify permissions
SELECT grantee, table_name, privilege_type
FROM information_schema.role_table_grants
WHERE grantee = 'rental' AND table_name = 'rental';

-- Test INSERT 
SET ROLE rentaluser;

-- Insert a new rental record
-- Checking existing data to use valid foreign keys
SELECT rental_id, rental_date, inventory_id, customer_id, return_date, staff_id
FROM public.rental
ORDER BY rental_id DESC
LIMIT 1;

-- Insert new row 
INSERT INTO public.rental (rental_date, inventory_id, customer_id, staff_id, last_update)
VALUES (CURRENT_TIMESTAMP, 1, 18 , 1, CURRENT_TIMESTAMP);


-- Verify insertion
SELECT * FROM public.rental 
WHERE rental_date::date = CURRENT_DATE 
ORDER BY rental_id DESC 
LIMIT 1;


-- Test UPDATE
UPDATE public.rental 
SET return_date = CURRENT_TIMESTAMP 
WHERE rental_id = (SELECT MAX(rental_id) FROM rental);

-- Verify update
SELECT rental_id, rental_date, return_date 
FROM public.rental 
ORDER BY rental_id DESC 
LIMIT 1;

RESET ROLE;


-- 5. Revoke INSERT permission from rental group
REVOKE INSERT ON TABLE public.rental FROM rental;

-- Verify revocation
SELECT grantee, table_name, privilege_type
FROM information_schema.role_table_grants
WHERE grantee = 'rental' AND table_name = 'rental';

-- Test that INSERT is denied (run as rentaluser)
SET ROLE rentaluser;

-- This should fail with permission denied error
INSERT INTO public.rental (rental_date, inventory_id, customer_id, staff_id, last_update)
VALUES (CURRENT_TIMESTAMP, 18, 81 , 1, CURRENT_TIMESTAMP);

RESET ROLE;


-- 6. Create personalized role for a specific customer
-- First, find a customer with rental and payment history
SELECT c.customer_id, c.first_name, c.last_name,
       COUNT(DISTINCT r.rental_id) as rental_count,
       COUNT(DISTINCT p.payment_id) as payment_count
FROM public.customer c
JOIN public.rental r ON c.customer_id = r.customer_id
JOIN public.payment p ON c.customer_id = p.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name
HAVING COUNT(DISTINCT r.rental_id) > 0 AND COUNT(DISTINCT p.payment_id) > 0
ORDER BY rental_count DESC
LIMIT 1;

-- Create role for a specific customer 
-- Adjust the name based on the customer you selected
CREATE ROLE client_karl_seal WITH LOGIN PASSWORD 'badpassword123';

-- Verify role creation
SELECT rolname, rolcanlogin 
FROM pg_roles 
WHERE rolname LIKE 'client_karl_seal';

-- Grant basic connection permission
GRANT CONNECT ON DATABASE dvdrental TO client_karl_seal;


-- Task 3: Implement Row-Level Security


-- customer_id = 526


-- 1. Enable Row-Level Security on rental table
ALTER TABLE public.rental ENABLE ROW LEVEL SECURITY;

-- Verify RLS is enabled
SELECT tablename, rowsecurity 
FROM pg_tables 
WHERE tablename = 'rental';


-- 2. Create policy for rental table
-- This policy allows the customer role to see only their own rentals
CREATE POLICY customer_rental_policy ON public.rental
    FOR ALL
    TO client_karl_seal
    USING (customer_id = 526);

-- Verify policy creation
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual
FROM pg_policies
WHERE tablename = 'rental';


-- 3. Enable Row-Level Security on payment table
ALTER TABLE public.payment ENABLE ROW LEVEL SECURITY;

-- Verify RLS is enabled
SELECT tablename, rowsecurity 
FROM pg_tables 
WHERE tablename = 'payment';


-- 4. Create policy for payment table
CREATE POLICY customer_payment_policy ON public.payment
    FOR ALL
    TO client_karl_seal
    USING (customer_id = 526);

-- Verify policy creation
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual
FROM pg_policies
WHERE tablename = 'payment';


-- 5. Grant SELECT permission to the customer role
GRANT SELECT ON public.rental TO client_karl_seal;
GRANT SELECT ON public.payment TO client_karl_seal;

-- Verify permissions
SELECT grantee, table_name, privilege_type
FROM information_schema.role_table_grants
WHERE grantee = 'client_karl_seal'
ORDER BY table_name;


-- 6. Test the row-level security 
SET ROLE client_karl_seal;

-- Query rental table - should only see rentals for customer_id = 1
SELECT rental_id, rental_date, customer_id, return_date
FROM public.rental
ORDER BY rental_date DESC
LIMIT 10;

-- Count total rentals visible to this user
SELECT COUNT(*) as my_rentals FROM public.rental;

-- Query payment table - should only see payments for customer_id = 1
SELECT payment_id, payment_date, customer_id, amount
FROM public.payment
ORDER BY payment_date DESC
LIMIT 10;

-- Count total payments visible to this user
SELECT COUNT(*) as my_payments FROM public.payment;

RESET ROLE;


-- 7. Verify RLS is working we are comparing results as superuser
SELECT 
    (SELECT COUNT(*) FROM rental WHERE customer_id = 526) as actual_rentals,
    (SELECT COUNT(*) FROM payment WHERE customer_id = 526) as actual_payments;-- we can see that the results are same

-- Try to query other customers' data as client_karl_seal (returns empty)
SET ROLE client_karl_seal;

-- This should return 0 rows even though other customers exist
SELECT COUNT(*) as other_customer_rentals 
FROM rental 
WHERE customer_id != 526;

RESET ROLE;

