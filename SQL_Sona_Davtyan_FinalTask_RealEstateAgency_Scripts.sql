

-- PART 1: DATABASE AND SCHEMA CREATION

-- Drop existing database if needed (for rerunability)
DROP DATABASE IF EXISTS real_estate_agency;

-- Create database
CREATE DATABASE real_estate_agency;

-- Create schema
CREATE SCHEMA IF NOT EXISTS agency;

-- PART 2: TABLE CREATION 

-- Table: agency.agents
-- Description: Stores information about real estate agents
CREATE TABLE agency.agents (
    agent_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(20) NOT NULL,
    hire_date DATE NOT NULL DEFAULT CURRENT_DATE,
    commission_rate DECIMAL(5,2) NOT NULL DEFAULT 2.50,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE agency.agents IS 'Real estate agents employed by the agency';
COMMENT ON COLUMN agency.agents.commission_rate IS 'Commission rate as percentage (e.g., 2.50 for 2.5%)';

-- Table: agency.clients
-- Description: Stores information about clients (buyers, sellers, landlords, tenants)
CREATE TABLE agency.clients (
    client_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(20) NOT NULL,
    client_type VARCHAR(20) NOT NULL, -- 'buyer', 'seller', 'both', 'tenant', 'landlord'
    registration_date DATE NOT NULL DEFAULT CURRENT_DATE,
    budget_min DECIMAL(12,2),
    budget_max DECIMAL(12,2),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE agency.clients IS 'Clients using the agency services';
COMMENT ON COLUMN agency.clients.client_type IS 'Type of client: buyer, seller, both, tenant, landlord';

-- Table: agency.properties
-- Description: Stores property listings
CREATE TABLE agency.properties (
    property_id SERIAL PRIMARY KEY,
    agent_id INT NOT NULL,
    address VARCHAR(200) NOT NULL,
    city VARCHAR(50) NOT NULL,
    state VARCHAR(2) NOT NULL,
    zip_code VARCHAR(10) NOT NULL,
    property_type VARCHAR(30) NOT NULL, -- 'house', 'apartment', 'condo', 'townhouse', etc.
    listing_type VARCHAR(20) NOT NULL, -- 'sale' or 'rent'
    price DECIMAL(12,2) NOT NULL,
    bedrooms INT NOT NULL,
    bathrooms DECIMAL(3,1) NOT NULL,
    area_sqft DECIMAL(8,2) NOT NULL,
    listing_date DATE NOT NULL DEFAULT CURRENT_DATE,
    status VARCHAR(20) NOT NULL DEFAULT 'active', -- 'active', 'pending', 'sold', 'rented', 'withdrawn'
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (agent_id) REFERENCES agency.agents(agent_id) ON DELETE RESTRICT
);

COMMENT ON TABLE agency.properties IS 'Property listings managed by the agency';
COMMENT ON COLUMN agency.properties.listing_type IS 'Whether property is for sale or rent';

-- Table: agency.transactions
-- Description: Stores completed real estate transactions
CREATE TABLE agency.transactions (
    transaction_id SERIAL PRIMARY KEY,
    property_id INT NOT NULL,
    buyer_client_id INT, -- Can be NULL for rental transactions
    seller_client_id INT, -- Can be NULL for rental transactions
    agent_id INT NOT NULL,
    transaction_type VARCHAR(20) NOT NULL, -- 'sale' or 'rental'
    transaction_date DATE NOT NULL DEFAULT CURRENT_DATE,
    sale_price DECIMAL(12,2) NOT NULL,
    commission_amount DECIMAL(10,2) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'pending', -- 'pending', 'completed', 'cancelled'
    closing_date DATE,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (property_id) REFERENCES agency.properties(property_id) ON DELETE RESTRICT,
    FOREIGN KEY (buyer_client_id) REFERENCES agency.clients(client_id) ON DELETE RESTRICT,
    FOREIGN KEY (seller_client_id) REFERENCES agency.clients(client_id) ON DELETE RESTRICT,
    FOREIGN KEY (agent_id) REFERENCES agency.agents(agent_id) ON DELETE RESTRICT
);

COMMENT ON TABLE agency.transactions IS 'Completed real estate transactions';
COMMENT ON COLUMN agency.transactions.commission_amount IS 'Commission earned by the agency on this transaction';

-- Table: agency.property_viewings (Many-to-Many Junction Table)
-- Description: Tracks property viewings scheduled for clients
CREATE TABLE agency.property_viewings (
    viewing_id SERIAL PRIMARY KEY,
    property_id INT NOT NULL,
    client_id INT NOT NULL,
    agent_id INT NOT NULL,
    viewing_date TIMESTAMP NOT NULL,
    duration_minutes INT DEFAULT 30,
    feedback TEXT,
    interest_level VARCHAR(20), -- 'high', 'medium', 'low', 'no_interest'
    status VARCHAR(20) NOT NULL DEFAULT 'scheduled', -- 'scheduled', 'completed', 'cancelled', 'no_show'
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (property_id) REFERENCES agency.properties(property_id) ON DELETE CASCADE,
    FOREIGN KEY (client_id) REFERENCES agency.clients(client_id) ON DELETE CASCADE,
    FOREIGN KEY (agent_id) REFERENCES agency.agents(agent_id) ON DELETE RESTRICT
);

COMMENT ON TABLE agency.property_viewings IS 'Junction table for many-to-many relationship between clients and properties';

-- Table: agency.market_data
-- Description: Stores market statistics and trends
CREATE TABLE agency.market_data (
    market_data_id SERIAL PRIMARY KEY,
    city VARCHAR(50) NOT NULL,
    state VARCHAR(2) NOT NULL,
    property_type VARCHAR(30) NOT NULL,
    avg_price DECIMAL(12,2) NOT NULL,
    median_price DECIMAL(12,2) NOT NULL,
    data_month DATE NOT NULL, -- First day of the month for which data applies
    total_listings INT NOT NULL,
    avg_days_on_market INT,
    price_per_sqft DECIMAL(8,2),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(city, state, property_type, data_month)
);

COMMENT ON TABLE agency.market_data IS 'Market statistics and pricing trends by location and property type';

-- PART 3: CHECK CONSTRAINTS

-- Constraint 1: Transaction date must be after January 1, 2024
ALTER TABLE agency.transactions
ADD CONSTRAINT chk_transaction_date_recent 
CHECK (transaction_date >= '2024-01-01');

COMMENT ON CONSTRAINT chk_transaction_date_recent ON agency.transactions IS 
'Ensures transaction dates are from 2024 onwards (business requirement)';

-- Constraint 2: Property price must be positive
ALTER TABLE agency.properties
ADD CONSTRAINT chk_property_price_positive 
CHECK (price > 0);

COMMENT ON CONSTRAINT chk_property_price_positive ON agency.properties IS 
'Property price must be greater than zero';

-- Constraint 3: Commission rate must be between 0 and 100 (percentage)
ALTER TABLE agency.agents
ADD CONSTRAINT chk_commission_rate_valid 
CHECK (commission_rate >= 0 AND commission_rate <= 100);

COMMENT ON CONSTRAINT chk_commission_rate_valid ON agency.agents IS 
'Commission rate must be a valid percentage between 0 and 100';

-- Constraint 4: Property bedrooms must be non-negative
ALTER TABLE agency.properties
ADD CONSTRAINT chk_bedrooms_non_negative 
CHECK (bedrooms >= 0);

COMMENT ON CONSTRAINT chk_bedrooms_non_negative ON agency.properties IS 
'Number of bedrooms cannot be negative (studios can have 0 bedrooms)';

-- Constraint 5: Property listing type must be specific values
ALTER TABLE agency.properties
ADD CONSTRAINT chk_listing_type_valid 
CHECK (listing_type IN ('sale', 'rent'));

COMMENT ON CONSTRAINT chk_listing_type_valid ON agency.properties IS 
'Listing type must be either sale or rent';

-- Constraint 6: Client type must be specific values
ALTER TABLE agency.clients
ADD CONSTRAINT chk_client_type_valid 
CHECK (client_type IN ('buyer', 'seller', 'both', 'tenant', 'landlord'));

COMMENT ON CONSTRAINT chk_client_type_valid ON agency.clients IS 
'Client type must be one of the predefined categories';

-- Constraint 7: Transaction sale price must be positive
ALTER TABLE agency.transactions
ADD CONSTRAINT chk_sale_price_positive 
CHECK (sale_price > 0);

COMMENT ON CONSTRAINT chk_sale_price_positive ON agency.transactions IS 
'Sale price in transaction must be positive';

-- Constraint 8: Property area must be positive
ALTER TABLE agency.properties
ADD CONSTRAINT chk_area_positive 
CHECK (area_sqft > 0);

COMMENT ON CONSTRAINT chk_area_positive ON agency.properties IS 
'Property area in square feet must be positive';

-- Constraint 9: Viewing date must be in the future when created (handled in application, but adding date check)
ALTER TABLE agency.property_viewings
ADD CONSTRAINT chk_viewing_date_valid 
CHECK (viewing_date >= '2024-01-01');

COMMENT ON CONSTRAINT chk_viewing_date_valid ON agency.property_viewings IS 
'Viewing date must be from 2024 onwards';

-- Constraint 10: Market data month must be valid
ALTER TABLE agency.market_data
ADD CONSTRAINT chk_market_data_month_valid 
CHECK (data_month >= '2024-01-01');

COMMENT ON CONSTRAINT chk_market_data_month_valid ON agency.market_data IS 
'Market data must be from 2024 onwards';

-- PART 4: INDEXES FOR PERFORMANCE

CREATE INDEX idx_properties_agent ON agency.properties(agent_id);
CREATE INDEX idx_properties_city ON agency.properties(city);
CREATE INDEX idx_properties_status ON agency.properties(status);
CREATE INDEX idx_transactions_property ON agency.transactions(property_id);
CREATE INDEX idx_transactions_agent ON agency.transactions(agent_id);
CREATE INDEX idx_transactions_date ON agency.transactions(transaction_date);
CREATE INDEX idx_viewings_property ON agency.property_viewings(property_id);
CREATE INDEX idx_viewings_client ON agency.property_viewings(client_id);
CREATE INDEX idx_viewings_date ON agency.property_viewings(viewing_date);

-- PART 5: SAMPLE DATA INSERTION (DML) - Last 3 months (Sep-Nov 2024)

-- Insert Agents (8 rows)
INSERT INTO agency.agents (first_name, last_name, email, phone, hire_date, commission_rate)
VALUES
    ('Sarah', 'Johnson', 'sarah.johnson@realestate.com', '555-0101', '2020-03-15', 3.00),
    ('Michael', 'Chen', 'michael.chen@realestate.com', '555-0102', '2021-06-20', 2.75),
    ('Emily', 'Rodriguez', 'emily.rodriguez@realestate.com', '555-0103', '2019-01-10', 3.25),
    ('David', 'Kim', 'david.kim@realestate.com', '555-0104', '2022-08-05', 2.50),
    ('Jessica', 'Williams', 'jessica.williams@realestate.com', '555-0105', '2020-11-30', 2.80),
    ('Robert', 'Brown', 'robert.brown@realestate.com', '555-0106', '2023-02-14', 2.50),
    ('Amanda', 'Taylor', 'amanda.taylor@realestate.com', '555-0107', '2021-09-22', 2.90),
    ('Christopher', 'Lee', 'christopher.lee@realestate.com', '555-0108', '2022-04-18', 2.60);

-- Insert Clients (10 rows)
INSERT INTO agency.clients (first_name, last_name, email, phone, client_type, registration_date, budget_min, budget_max)
VALUES
    ('John', 'Smith', 'john.smith@email.com', '555-1001', 'buyer', '2024-09-01', 300000, 450000),
    ('Maria', 'Garcia', 'maria.garcia@email.com', '555-1002', 'seller', '2024-09-05', NULL, NULL),
    ('James', 'Wilson', 'james.wilson@email.com', '555-1003', 'both', '2024-09-10', 500000, 700000),
    ('Linda', 'Martinez', 'linda.martinez@email.com', '555-1004', 'buyer', '2024-09-15', 250000, 350000),
    ('Thomas', 'Anderson', 'thomas.anderson@email.com', '555-1005', 'tenant', '2024-10-01', NULL, NULL),
    ('Patricia', 'Davis', 'patricia.davis@email.com', '555-1006', 'landlord', '2024-10-05', NULL, NULL),
    ('Richard', 'Thompson', 'richard.thompson@email.com', '555-1007', 'buyer', '2024-10-10', 400000, 550000),
    ('Jennifer', 'White', 'jennifer.white@email.com', '555-1008', 'seller', '2024-10-20', NULL, NULL),
    ('Daniel', 'Harris', 'daniel.harris@email.com', '555-1009', 'both', '2024-11-01', 600000, 800000),
    ('Susan', 'Clark', 'susan.clark@email.com', '555-1010', 'buyer', '2024-11-10', 350000, 500000);

-- Insert Properties (12 rows)
INSERT INTO agency.properties (agent_id, address, city, state, zip_code, property_type, listing_type, price, bedrooms, bathrooms, area_sqft, listing_date, status, description)
VALUES
    (1, '123 Oak Street', 'Springfield', 'IL', '62701', 'house', 'sale', 425000, 4, 2.5, 2400, '2024-09-01', 'active', 'Beautiful single-family home with modern amenities'),
    (2, '456 Maple Avenue', 'Springfield', 'IL', '62702', 'condo', 'sale', 285000, 2, 2.0, 1200, '2024-09-05', 'active', 'Luxury condo in downtown area'),
    (3, '789 Pine Road', 'Springfield', 'IL', '62703', 'apartment', 'rent', 1800, 2, 1.0, 950, '2024-09-10', 'active', 'Modern apartment with great amenities'),
    (4, '321 Elm Street', 'Springfield', 'IL', '62704', 'townhouse', 'sale', 345000, 3, 2.5, 1800, '2024-09-15', 'sold', 'Charming townhouse in quiet neighborhood'),
    (5, '654 Cedar Lane', 'Chicago', 'IL', '60601', 'house', 'sale', 675000, 5, 3.0, 3200, '2024-10-01', 'active', 'Spacious family home with large backyard'),
    (6, '987 Birch Court', 'Chicago', 'IL', '60602', 'condo', 'sale', 425000, 3, 2.0, 1600, '2024-10-05', 'pending', 'Stunning condo with city views'),
    (7, '147 Willow Drive', 'Chicago', 'IL', '60603', 'apartment', 'rent', 2500, 3, 2.0, 1400, '2024-10-10', 'rented', 'Luxury apartment with parking'),
    (8, '258 Spruce Way', 'Peoria', 'IL', '61601', 'house', 'sale', 310000, 3, 2.0, 1900, '2024-10-20', 'active', 'Well-maintained home in excellent location'),
    (1, '369 Ash Boulevard', 'Peoria', 'IL', '61602', 'townhouse', 'sale', 265000, 2, 1.5, 1400, '2024-11-01', 'active', 'Cozy townhouse perfect for first-time buyers'),
    (2, '741 Poplar Street', 'Rockford', 'IL', '61101', 'house', 'sale', 385000, 4, 2.5, 2200, '2024-11-05', 'active', 'Move-in ready home with updated kitchen'),
    (3, '852 Walnut Place', 'Rockford', 'IL', '61102', 'condo', 'sale', 195000, 1, 1.0, 750, '2024-11-10', 'active', 'Affordable condo near shopping and dining'),
    (4, '963 Cherry Avenue', 'Naperville', 'IL', '60540', 'house', 'sale', 525000, 4, 3.0, 2800, '2024-11-15', 'active', 'Elegant home in prestigious neighborhood');

-- Insert Transactions (8 rows) - For sold/rented properties
INSERT INTO agency.transactions (property_id, buyer_client_id, seller_client_id, agent_id, transaction_type, transaction_date, sale_price, commission_amount, status, closing_date)
VALUES
    (4, 1, 2, 4, 'sale', '2024-10-15', 345000, 10350.00, 'completed', '2024-10-30'),
    (7, 5, 6, 7, 'rental', '2024-10-25', 2500, 2500.00, 'completed', '2024-11-01'),
    (6, 7, 8, 6, 'sale', '2024-11-10', 425000, 11687.50, 'pending', '2024-12-15'),
    (1, 4, NULL, 1, 'sale', '2024-11-20', 425000, 12750.00, 'pending', '2024-12-20'),
    (2, 10, NULL, 2, 'sale', '2024-11-25', 285000, 7837.50, 'pending', '2024-12-28'),
    (5, 9, NULL, 5, 'sale', '2024-09-20', 675000, 18900.00, 'completed', '2024-10-05'),
    (8, 3, NULL, 8, 'sale', '2024-11-05', 310000, 7750.00, 'pending', '2024-12-10'),
    (10, 7, NULL, 2, 'sale', '2024-11-18', 385000, 10010.00, 'pending', '2024-12-22');


-- Insert Property Viewings (18 rows) - Many-to-many relationship

INSERT INTO agency.property_viewings (property_id, client_id, agent_id, viewing_date, duration_minutes, feedback, interest_level, status)
VALUES
    (1, 1, 1, '2024-09-05 10:00:00', 45, 'Very interested, wants second viewing', 'high', 'completed'),
    (1, 4, 1, '2024-09-08 14:00:00', 30, 'Likes the property but concerned about price', 'medium', 'completed'),
    (2, 1, 2, '2024-09-10 11:00:00', 40, 'Not suitable for family needs', 'low', 'completed'),
    (2, 10, 2, '2024-09-15 15:00:00', 35, 'Perfect size and location', 'high', 'completed'),
    (4, 1, 4, '2024-09-20 09:00:00', 50, 'Made an offer', 'high', 'completed'),
    (5, 9, 5, '2024-09-25 13:00:00', 60, 'Excellent property, ready to buy', 'high', 'completed'),
    (6, 7, 6, '2024-10-08 10:30:00', 45, 'Impressed with views', 'high', 'completed'),
    (7, 5, 7, '2024-10-12 16:00:00', 30, 'Perfect for our needs', 'high', 'completed'),
    (8, 3, 8, '2024-10-22 11:00:00', 40, 'Good value for money', 'high', 'completed'),
    (9, 4, 1, '2024-11-03 14:00:00', 35, 'Too small', 'low', 'completed'),
    (10, 7, 2, '2024-11-08 10:00:00', 45, 'Very interested', 'high', 'completed'),
    (11, 10, 3, '2024-11-12 15:30:00', 30, 'Great starter home', 'medium', 'completed'),
    (12, 9, 4, '2024-11-16 13:00:00', 50, 'Love the neighborhood', 'high', 'completed'),
    (5, 3, 5, '2024-11-20 09:30:00', 40, NULL, 'medium', 'scheduled'),
    (9, 1, 1, '2024-11-25 11:00:00', 30, NULL, NULL, 'scheduled'),
    (11, 4, 3, '2024-11-28 14:30:00', 35, NULL, NULL, 'scheduled'),
    (12, 10, 4, '2024-12-02 10:00:00', 45, NULL, NULL, 'scheduled'),
    (1, 7, 1, '2024-12-05 15:00:00', 40, NULL, NULL, 'scheduled');

-- Insert Market Data (9 rows) - Last 3 months

INSERT INTO agency.market_data (city, state, property_type, avg_price, median_price, data_month, total_listings, avg_days_on_market, price_per_sqft)
VALUES
    ('Springfield', 'IL', 'house', 385000, 375000, '2024-09-01', 145, 32, 185.50),
    ('Springfield', 'IL', 'condo', 265000, 255000, '2024-09-01', 78, 28, 215.75),
    ('Springfield', 'IL', 'townhouse', 295000, 285000, '2024-09-01', 56, 30, 195.25),
    ('Chicago', 'IL', 'house', 625000, 595000, '2024-10-01', 423, 38, 245.80),
    ('Chicago', 'IL', 'condo', 445000, 425000, '2024-10-01', 567, 25, 285.50),
    ('Peoria', 'IL', 'house', 295000, 285000, '2024-10-01', 89, 35, 165.30),
    ('Springfield', 'IL', 'house', 395000, 385000, '2024-11-01', 152, 30, 192.75),
    ('Chicago', 'IL', 'condo', 455000, 435000, '2024-11-01', 589, 23, 295.20),
    ('Rockford', 'IL', 'house', 285000, 275000, '2024-11-01', 112, 40, 155.45);

-- PART 6: FUNCTIONS

-- ----------------------------------------------------------------------------
-- Function 5.1: Update any column in any table
-- Description: Generic update function that can modify any column value
-- Parameters:
--   - p_table_name: Name of the table to update
--   - p_primary_key_column: Name of the primary key column
--   - p_primary_key_value: Value of the primary key
--   - p_column_name: Name of the column to update
--   - p_new_value: New value for the column
-- Returns: Boolean indicating success
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION agency.update_record(
    p_table_name TEXT,
    p_primary_key_column TEXT,
    p_primary_key_value TEXT,
    p_column_name TEXT,
    p_new_value TEXT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    v_sql TEXT;
    v_rows_affected INT;
BEGIN
    -- Validate table exists in our schema
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.tables 
        WHERE table_schema = 'agency' 
        AND table_name = p_table_name
    ) THEN
        RAISE EXCEPTION 'Table % does not exist in agency schema', p_table_name;
    END IF;
    
    -- Validate column exists in the table
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'agency' 
        AND table_name = p_table_name 
        AND column_name = p_column_name
    ) THEN
        RAISE EXCEPTION 'Column % does not exist in table %', p_column_name, p_table_name;
    END IF;
    
    -- Build dynamic SQL with schema qualification
    v_sql := format(
        'UPDATE agency.%I SET %I = %L, updated_at = CURRENT_TIMESTAMP WHERE %I = %L',
        p_table_name,
        p_column_name,
        p_new_value,
        p_primary_key_column,
        p_primary_key_value
    );
    
    -- Execute the update
    EXECUTE v_sql;
    
    -- Get number of affected rows
    GET DIAGNOSTICS v_rows_affected = ROW_COUNT;
    
    -- Return true if at least one row was updated
    IF v_rows_affected > 0 THEN
        RAISE NOTICE 'Successfully updated % row(s) in table %', v_rows_affected, p_table_name;
        RETURN TRUE;
    ELSE
        RAISE NOTICE 'No rows updated. Primary key value % not found in table %', p_primary_key_value, p_table_name;
        RETURN FALSE;
    END IF;
    
EXCEPTION
    WHEN OTHERS THEN
        RAISE EXCEPTION 'Error updating record: %', SQLERRM;
        RETURN FALSE;
END;
$$;

COMMENT ON FUNCTION agency.update_record IS 'Generic function to update any column in specified table using primary key';

-- ----------------------------------------------------------------------------
-- Function 5.2: Add new transaction
-- Description: Inserts a new transaction using natural keys (emails, address)
-- Parameters: All transaction details using natural identifiers
-- Returns: transaction_id of newly created transaction
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION agency.add_transaction(
    p_property_address TEXT,
    p_agent_email TEXT,
    p_transaction_type VARCHAR(20),
    p_sale_price DECIMAL(12,2),
    p_commission_rate DECIMAL(5,2) DEFAULT NULL,
    p_closing_date DATE DEFAULT NULL,
    p_buyer_email TEXT DEFAULT NULL,
    p_seller_email TEXT DEFAULT NULL
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_property_id INT;
    v_buyer_id INT;
    v_seller_id INT;
    v_agent_id INT;
    v_commission_amount DECIMAL(10,2);
    v_transaction_id INT;
    v_agent_commission_rate DECIMAL(5,2);
BEGIN
    -- Find property by address
    SELECT property_id INTO v_property_id
    FROM agency.properties
    WHERE address = p_property_address
    LIMIT 1;
    
    IF v_property_id IS NULL THEN
        RAISE EXCEPTION 'Property with address "%" not found', p_property_address;
    END IF;
    
    -- Find buyer by email (if provided)
    IF p_buyer_email IS NOT NULL THEN
        SELECT client_id INTO v_buyer_id
        FROM agency.clients
        WHERE email = p_buyer_email;
        
        IF v_buyer_id IS NULL THEN
            RAISE EXCEPTION 'Buyer with email "%" not found', p_buyer_email;
        END IF;
    END IF;
    
    -- Find seller by email (if provided)
    IF p_seller_email IS NOT NULL THEN
        SELECT client_id INTO v_seller_id
        FROM agency.clients
        WHERE email = p_seller_email;
        
        IF v_seller_id IS NULL THEN
            RAISE EXCEPTION 'Seller with email "%" not found', p_seller_email;
        END IF;
    END IF;
    
    -- Find agent by email and get their commission rate
    SELECT agent_id, commission_rate INTO v_agent_id, v_agent_commission_rate
    FROM agency.agents
    WHERE email = p_agent_email;
    
    IF v_agent_id IS NULL THEN
        RAISE EXCEPTION 'Agent with email "%" not found', p_agent_email;
    END IF;
    
    -- Calculate commission amount
    -- Use provided commission rate or agent's default rate
    IF p_commission_rate IS NOT NULL THEN
        v_commission_amount := p_sale_price * (p_commission_rate / 100);
    ELSE
        v_commission_amount := p_sale_price * (v_agent_commission_rate / 100);
    END IF;
    
    -- Insert transaction
    INSERT INTO agency.transactions (
        property_id,
        buyer_client_id,
        seller_client_id,
        agent_id,
        transaction_type,
        sale_price,
        commission_amount,
        status,
        closing_date
    )
    VALUES (
        v_property_id,
        v_buyer_id,
        v_seller_id,
        v_agent_id,
        p_transaction_type,
        p_sale_price,
        v_commission_amount,
        'pending',
        p_closing_date
    )
    RETURNING transaction_id INTO v_transaction_id;
    
    -- Update property status
    IF p_transaction_type = 'sale' THEN
        UPDATE properties SET status = 'pending' WHERE property_id = v_property_id;
    ELSIF p_transaction_type = 'rental' THEN
        UPDATE properties SET status = 'rented' WHERE property_id = v_property_id;
    END IF;
    
    RAISE NOTICE 'Transaction created successfully with ID: %', v_transaction_id;
    RAISE NOTICE 'Commission amount: $%', v_commission_amount;
    
    RETURN v_transaction_id;
    
EXCEPTION
    WHEN OTHERS THEN
        RAISE EXCEPTION 'Error creating transaction: %', SQLERRM;
END;
$$;


COMMENT ON FUNCTION agency.add_transaction IS 'Adds new transaction using natural keys (emails, address)';

-- PART 7: ANALYTICAL VIEW FOR MOST RECENT QUARTER

-- View: agency.quarterly_analytics
-- Description: Comprehensive analytics for the most recent quarter in database
-- Excludes: Surrogate keys, duplicates
-- Includes: Transaction summaries, property stats, agent performance

CREATE OR REPLACE VIEW agency.quarterly_analytics AS
WITH recent_quarter AS (
    -- Find the most recent quarter in the database
    SELECT 
        DATE_TRUNC('quarter', MAX(transaction_date)) AS quarter_start,
        DATE_TRUNC('quarter', MAX(transaction_date)) + INTERVAL '3 months' - INTERVAL '1 day' AS quarter_end
    FROM agency.transactions
),
transaction_summary AS (
    SELECT
        t.transaction_type,
        COUNT(*) AS total_transactions,
        SUM(t.sale_price) AS total_sales_volume,
        AVG(t.sale_price) AS avg_sale_price,
        SUM(t.commission_amount) AS total_commission,
        AVG(t.commission_amount) AS avg_commission
    FROM agency.transactions t
    CROSS JOIN recent_quarter rq
    WHERE t.transaction_date >= rq.quarter_start 
      AND t.transaction_date <= rq.quarter_end
      AND t.status = 'completed'
    GROUP BY t.transaction_type
),
agent_performance AS (
    SELECT
        a.first_name || ' ' || a.last_name AS agent_name,
        a.email AS agent_email,
        COUNT(t.transaction_id) AS transactions_count,
        SUM(t.commission_amount) AS total_commission_earned,
        AVG(t.commission_amount) AS avg_commission_per_deal,
        STRING_AGG(DISTINCT t.transaction_type, ', ') AS transaction_types
    FROM agency.agents a
    JOIN agency.transactions t ON a.agent_id = t.agent_id
    CROSS JOIN recent_quarter rq
    WHERE t.transaction_date >= rq.quarter_start 
      AND t.transaction_date <= rq.quarter_end
      AND t.status = 'completed'
    GROUP BY a.agent_id, a.first_name, a.last_name, a.email
),
property_stats AS (
    SELECT
        p.city,
        p.property_type,
        p.listing_type,
        COUNT(*) AS properties_listed,
        AVG(p.price) AS avg_listing_price,
        MIN(p.price) AS min_price,
        MAX(p.price) AS max_price,
        AVG(p.area_sqft) AS avg_area_sqft
    FROM agency.properties p
    CROSS JOIN recent_quarter rq
    WHERE p.listing_date >= rq.quarter_start 
      AND p.listing_date <= rq.quarter_end
    GROUP BY p.city, p.property_type, p.listing_type
),
viewing_stats AS (
    SELECT
        COUNT(*) AS total_viewings,
        COUNT(DISTINCT pv.property_id) AS properties_viewed,
        COUNT(DISTINCT pv.client_id) AS unique_clients,
        AVG(pv.duration_minutes) AS avg_viewing_duration,
        COUNT(CASE WHEN pv.interest_level = 'high' THEN 1 END) AS high_interest_count,
        ROUND(
            100.0 * COUNT(CASE WHEN pv.interest_level = 'high' THEN 1 END) / 
            NULLIF(COUNT(*), 0), 
            2
        ) AS high_interest_percentage
    FROM agency.property_viewings pv
    CROSS JOIN recent_quarter rq
    WHERE pv.viewing_date >= rq.quarter_start 
      AND pv.viewing_date <= rq.quarter_end
      AND pv.status = 'completed'
)
SELECT
    -- Quarter Information
    TO_CHAR(rq.quarter_start, 'YYYY-Q') AS quarter,
    rq.quarter_start AS quarter_start_date,
    rq.quarter_end AS quarter_end_date,
    
    -- Overall Transaction Metrics
    COALESCE(SUM(ts.total_transactions), 0) AS total_transactions,
    COALESCE(SUM(ts.total_sales_volume), 0) AS total_sales_volume,
    COALESCE(AVG(ts.avg_sale_price), 0) AS overall_avg_sale_price,
    COALESCE(SUM(ts.total_commission), 0) AS total_commission_earned,
    
    -- Top Performing Agent
    (SELECT ap.agent_name FROM agent_performance ap ORDER BY ap.total_commission_earned DESC LIMIT 1) AS top_agent_by_commission,
    (SELECT ap.total_commission_earned FROM agent_performance ap ORDER BY ap.total_commission_earned DESC LIMIT 1) AS top_agent_commission,
    
    -- Property Market Stats
    (SELECT COUNT(*) FROM property_stats) AS distinct_market_segments,
    (SELECT SUM(ps.properties_listed) FROM property_stats ps) AS total_properties_listed,
    
    -- Viewing Activity
    vs.total_viewings,
    vs.properties_viewed,
    vs.unique_clients AS clients_viewing,
    vs.avg_viewing_duration AS avg_viewing_duration_minutes,
    vs.high_interest_percentage AS high_interest_rate_percent,
    
    -- Sales vs Rental Split
    ROUND(
        100.0 * COALESCE(
            (SELECT ts2.total_transactions FROM transaction_summary ts2 WHERE ts2.transaction_type = 'sale'), 
            0
        ) / 
        NULLIF(COALESCE(SUM(ts.total_transactions), 0), 0),
        2
    ) AS sale_percentage,
    ROUND(
        100.0 * COALESCE(
            (SELECT ts2.total_transactions FROM transaction_summary ts2 WHERE ts2.transaction_type = 'rental'), 
            0
        ) / 
        NULLIF(COALESCE(SUM(ts.total_transactions), 0), 0),
        2
    ) AS rental_percentage
    
FROM recent_quarter rq
CROSS JOIN transaction_summary ts
CROSS JOIN viewing_stats vs
GROUP BY 
    rq.quarter_start, 
    rq.quarter_end,
    vs.total_viewings,
    vs.properties_viewed,
    vs.unique_clients,
    vs.avg_viewing_duration,
    vs.high_interest_percentage;

COMMENT ON VIEW agency.quarterly_analytics IS 'Analytics for the most recent quarter without surrogate keys or duplicates';

-- PART 8: READ-ONLY ROLE FOR MANAGER

-- Create read-only role for managers
DROP ROLE IF EXISTS agency_manager_readonly;
CREATE ROLE agency_manager_readonly WITH LOGIN PASSWORD 'Manager2024!Secure';

-- Grant connection to database
GRANT CONNECT ON DATABASE real_estate_agency TO agency_manager_readonly;

-- Grant usage on schema
GRANT USAGE ON SCHEMA agency TO agency_manager_readonly;

-- Grant SELECT on all tables
GRANT SELECT ON ALL TABLES IN SCHEMA agency TO agency_manager_readonly;

-- Grant SELECT on all sequences (for viewing sequence values, not modifying)
GRANT SELECT ON ALL SEQUENCES IN SCHEMA agency TO agency_manager_readonly;

-- Ensure future tables are also readable
ALTER DEFAULT PRIVILEGES IN SCHEMA agency GRANT SELECT ON TABLES TO agency_manager_readonly;

-- Explicitly grant SELECT on the view
GRANT SELECT ON agency.quarterly_analytics TO agency_manager_readonly;

COMMENT ON ROLE agency_manager_readonly IS 'Read-only role for managers to view analytics and data';

-- PART 9: USAGE

-- Example 1: Using the update function
-- Update agent commission rate
SELECT agency.update_record(
    'agents',           -- table name
    'agent_id',         -- primary key column
    '1',                -- primary key value
    'commission_rate',  -- column to update
    '3.50'              -- new value
);


-- Example 2: Query the quarterly analytics view
SELECT * FROM agency.quarterly_analytics;


-- Example 4: Test manager role permissions 
-- SET ROLE agency_manager_readonly
-- This should work:
-- SELECT * FROM agency.agents;
-- This should fail:
-- UPDATE agency.agents SET commission_rate = 5.0 WHERE agent_id = 1;
-- RESET ROLE;



