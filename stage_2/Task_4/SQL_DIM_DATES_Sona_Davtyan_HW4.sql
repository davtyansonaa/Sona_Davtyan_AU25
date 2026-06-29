CREATE TABLE IF NOT EXISTS BL_DM.DIM_DATE (
    DATE_SURR_ID     INT           NOT NULL,   -- PK: YYYYMMDD
    FULL_DATE        DATE          NOT NULL,
    YEAR             SMALLINT      NOT NULL,
    QUARTER          CHAR(2)       NOT NULL,   -- Q1, Q2, Q3, Q4
    MONTH            VARCHAR(10)   NOT NULL,   -- 'January' … 'December'
    MONTH_NUMBER     SMALLINT      NOT NULL,   -- 1 … 12
    DAY_OF_WEEK      VARCHAR(10)   NOT NULL,   -- 'Monday' … 'Sunday'
    DAY_OF_WEEK_NO   SMALLINT      NOT NULL,   -- 1 = Monday … 7 = Sunday
    IS_WEEKEND       CHAR(1)       NOT NULL    CHECK (IS_WEEKEND IN ('Y','N')),
    FISCAL_PERIOD    VARCHAR(10)   NOT NULL,   -- same as quarter
    INSERT_DT        TIMESTAMP     NOT NULL DEFAULT NOW(),
 
    CONSTRAINT pk_dim_date PRIMARY KEY (DATE_SURR_ID)
);
