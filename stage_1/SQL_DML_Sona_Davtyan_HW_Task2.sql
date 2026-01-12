-- ========================================
-- Task 2: DELETE vs TRUNCATE Investigation
-- ========================================

-- ========================================
-- STEP 1: Create and populate table
-- ========================================
CREATE TABLE table_to_delete AS 
SELECT 'veeeeeeery_long_string' || x AS col 
FROM generate_series(1,(10^7)::int) x;

-- ========================================
-- STEP 2: Check initial space consumption
-- ========================================
SELECT 
    table_name,
    row_estimate::bigint AS rows,
    pg_size_pretty(total_bytes) AS total,
    pg_size_pretty(index_bytes) AS index,
    pg_size_pretty(toast_bytes) AS toast,
    pg_size_pretty(table_bytes) AS table_size
FROM (
    SELECT 
        *,
        total_bytes - index_bytes - COALESCE(toast_bytes, 0) AS table_bytes
    FROM (
        SELECT 
            c.oid,
            nspname AS table_schema,
            relname AS table_name,
            c.reltuples AS row_estimate,
            pg_total_relation_size(c.oid) AS total_bytes,
            pg_indexes_size(c.oid) AS index_bytes,
            pg_total_relation_size(reltoastrelid) AS toast_bytes
        FROM pg_class c
        LEFT JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE relkind = 'r'
    ) a
) a
WHERE table_name LIKE '%table_to_delete%';
--575 MB of space
-- ========================================
-- STEP 3a: DELETE operation (time it!)
-- ========================================
-- Start timing
EXPLAIN ANALYZE
DELETE FROM table_to_delete 
WHERE REPLACE(col, 'veeeeeeery_long_string', '')::int % 3 = 0;
-- Record the execution time!
-- it took 14 seconds to execute this

-- ========================================
-- STEP 3b: Check space after DELETE
-- ========================================
SELECT 
    table_name,
    row_estimate::bigint AS rows,
    pg_size_pretty(total_bytes) AS total,
    pg_size_pretty(index_bytes) AS index,
    pg_size_pretty(toast_bytes) AS toast,
    pg_size_pretty(table_bytes) AS table_size
FROM (
    SELECT 
        *,
        total_bytes - index_bytes - COALESCE(toast_bytes, 0) AS table_bytes
    FROM (
        SELECT 
            c.oid,
            nspname AS table_schema,
            relname AS table_name,
            c.reltuples AS row_estimate,
            pg_total_relation_size(c.oid) AS total_bytes,
            pg_indexes_size(c.oid) AS index_bytes,
            pg_total_relation_size(reltoastrelid) AS toast_bytes
        FROM pg_class c
        LEFT JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE relkind = 'r'
    ) a
) a
WHERE table_name LIKE '%table_to_delete%';
-- still takes 575 MB of space

-- ========================================
-- STEP 3c: VACUUM FULL VERBOSE
-- ========================================
VACUUM FULL VERBOSE table_to_delete;
--7.1 seconds to execute
-- ========================================
-- STEP 3d: Check space after VACUUM FULL
-- ========================================
SELECT 
    table_name,
    row_estimate::bigint AS rows,
    pg_size_pretty(total_bytes) AS total,
    pg_size_pretty(index_bytes) AS index,
    pg_size_pretty(toast_bytes) AS toast,
    pg_size_pretty(table_bytes) AS table_size
FROM (
    SELECT 
        *,
        total_bytes - index_bytes - COALESCE(toast_bytes, 0) AS table_bytes
    FROM (
        SELECT 
            c.oid,
            nspname AS table_schema,
            relname AS table_name,
            c.reltuples AS row_estimate,
            pg_total_relation_size(c.oid) AS total_bytes,
            pg_indexes_size(c.oid) AS index_bytes,
            pg_total_relation_size(reltoastrelid) AS toast_bytes
        FROM pg_class c
        LEFT JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE relkind = 'r'
    ) a
) a
WHERE table_name LIKE '%table_to_delete%';
-- takes 383 MB of space
-- ========================================
-- STEP 3e: Recreate table for TRUNCATE test
-- ========================================
DROP TABLE IF EXISTS table_to_delete;

CREATE TABLE table_to_delete AS 
SELECT 'veeeeeeery_long_string' || x AS col 
FROM generate_series(1,(10^7)::int) x;

-- Verify recreation
SELECT 
    table_name,
    row_estimate::bigint AS rows,
    pg_size_pretty(total_bytes) AS total
FROM (
    SELECT 
        *,
        total_bytes - index_bytes - COALESCE(toast_bytes, 0) AS table_bytes
    FROM (
        SELECT 
            c.oid,
            nspname AS table_schema,
            relname AS table_name,
            c.reltuples AS row_estimate,
            pg_total_relation_size(c.oid) AS total_bytes,
            pg_indexes_size(c.oid) AS index_bytes,
            pg_total_relation_size(reltoastrelid) AS toast_bytes
        FROM pg_class c
        LEFT JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE relkind = 'r'
    ) a
) a
WHERE table_name LIKE '%table_to_delete%';

-- ========================================
-- STEP 4a: TRUNCATE operation (time it!)
-- ========================================


TRUNCATE table_to_delete;
--took 1.2 s to complete

-- ========================================
-- STEP 4b & 4c: Check space after TRUNCATE
-- ========================================
SELECT 
    table_name,
    row_estimate::bigint AS rows,
    pg_size_pretty(total_bytes) AS total,
    pg_size_pretty(index_bytes) AS index,
    pg_size_pretty(toast_bytes) AS toast,
    pg_size_pretty(table_bytes) AS table_size
FROM (
    SELECT 
        *,
        total_bytes - index_bytes - COALESCE(toast_bytes, 0) AS table_bytes
    FROM (
        SELECT 
            c.oid,
            nspname AS table_schema,
            relname AS table_name,
            c.reltuples AS row_estimate,
            pg_total_relation_size(c.oid) AS total_bytes,
            pg_indexes_size(c.oid) AS index_bytes,
            pg_total_relation_size(reltoastrelid) AS toast_bytes
        FROM pg_class c
        LEFT JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE relkind = 'r'
    ) a
) a
WHERE table_name LIKE '%table_to_delete%';
--consuming no space
-- ========================================
-- CLEANUP 
-- ========================================
DROP TABLE IF EXISTS table_to_delete;


-- 5. Hand over your investigation's results to your trainer. 
/*
INVESTIGATION RESULTS
====================

INITIAL STATE:
- Rows: 10,000,000
- Total Size: 575 MB

AFTER DELETE (1/3 of rows):
- Rows: ~6,666,667
- Total Size: 575 MB (unchanged!)
- Execution Time: 14 seconds

AFTER VACUUM FULL:
- Rows: ~6,666,667
- Total Size: 383 MB (~2/3 of original)
- Execution Time: 7.1 seconds

AFTER TRUNCATE (all rows):
- Rows: 0
- Total Size: 0 KB 
- Execution Time: 1.2 seconds

CONCLUSIONS:
1. DELETE: Slower, doesn't immediately reclaim space, requires VACUUM
2. TRUNCATE: Much faster, immediately reclaims space
My conclusion is to use DELETE when I need conditional removal, small datasets, transactional safety
and to use TRUNCATE for clearing entire tables, it is much faster and we can reclaim space immediatly

*/