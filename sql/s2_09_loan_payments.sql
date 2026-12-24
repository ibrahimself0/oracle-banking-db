-- =============================================================
-- s2_09_loan_payments.sql - Section 2, point 9
-- Improve the repeated query that returns loan payments for one customer.
--
-- Prerequisites:
--   1) Run 12_bulk_seed.sql.
--   2) Capture BOTH point 9 and point 10 baselines first.
--   3) Run as HOMEWORKU with the PLUSTRACE role enabled.
-- =============================================================
SET ECHO OFF
SET VERIFY OFF
SET FEEDBACK ON
SET LINESIZE 220
SET PAGESIZE 200
SET LONG 100000
SET LONGCHUNKSIZE 100000
SET ARRAYSIZE 100
SET TIMING ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL s2_09_loan_payments_output.log

SHOW USER
DEFINE target_customer_id = 100000

PROMPT ===== Point 9: create the supporting indexes =====

-- Starts with Customer_ID because the query searches for one customer.
-- Loan_ID and Loan_Amount make the index cover the needed Loan columns.
CREATE INDEX idx_loan_customer_cov
ON Loan (Customer_ID, Loan_ID, Loan_Amount);

-- Customer_ID and Loan_ID are the filtering/join columns. The remaining
-- columns cover all Loan_Payment values selected by the point 9 query.
CREATE INDEX idx_lp_customer_loan_cov
ON Loan_Payment (
    Customer_ID,
    Loan_ID,
    Payment_Date,
    Payment_ID,
    Payment_Amount,
    Remaining_Balance,
    Payment_Status,
    Late_Fee
);

PROMPT ===== Gather statistics for the changed tables and indexes =====
BEGIN
    DBMS_STATS.GATHER_TABLE_STATS(
        ownname          => USER,
        tabname          => 'LOAN',
        estimate_percent => DBMS_STATS.AUTO_SAMPLE_SIZE,
        method_opt       => 'FOR ALL COLUMNS SIZE 1',
        cascade          => TRUE
    );

    DBMS_STATS.GATHER_TABLE_STATS(
        ownname          => USER,
        tabname          => 'LOAN_PAYMENT',
        estimate_percent => DBMS_STATS.AUTO_SAMPLE_SIZE,
        method_opt       => 'FOR ALL COLUMNS SIZE 1',
        cascade          => TRUE
    );
END;
/

PROMPT ===== Point 9 index definitions and sizes =====
COLUMN index_name FORMAT A30
COLUMN column_name FORMAT A25
COLUMN segment_name FORMAT A30

SELECT index_name, column_position, column_name
FROM user_ind_columns
WHERE index_name IN ('IDX_LOAN_CUSTOMER_COV', 'IDX_LP_CUSTOMER_LOAN_COV')
ORDER BY index_name, column_position;

SELECT segment_name, ROUND(bytes/1024/1024, 3) AS size_mb
FROM user_segments
WHERE segment_name IN ('IDX_LOAN_CUSTOMER_COV', 'IDX_LP_CUSTOMER_LOAN_COV')
ORDER BY segment_name;

PROMPT ===== Point 9 EXPLAIN PLAN after indexes =====
DELETE FROM plan_table WHERE statement_id = 'S2_09_AFTER';
COMMIT;

EXPLAIN PLAN
SET STATEMENT_ID = 'S2_09_AFTER'
FOR
SELECT c.Customer_ID,
       c.First_Name || ' ' || c.Last_Name AS Full_Name,
       l.Loan_ID,
       l.Loan_Amount,
       lp.Payment_ID,
       lp.Payment_Date,
       lp.Payment_Amount,
       lp.Remaining_Balance,
       lp.Payment_Status,
       NVL(lp.Late_Fee, 0) AS Late_Fee
FROM Customer c
JOIN Loan l
  ON l.Customer_ID = c.Customer_ID
JOIN Loan_Payment lp
  ON lp.Loan_ID = l.Loan_ID
 AND lp.Customer_ID = c.Customer_ID
WHERE c.Customer_ID = &target_customer_id
ORDER BY lp.Payment_Date, lp.Payment_ID;

SELECT plan_table_output
FROM TABLE(
    DBMS_XPLAN.DISPLAY(
        'PLAN_TABLE',
        'S2_09_AFTER',
        'TYPICAL +ALIAS +BYTES'
    )
);

PROMPT ===== Point 9 AFTER indexes - run 1 (cache warm-up) =====
SET FEEDBACK OFF
SET AUTOTRACE TRACEONLY STATISTICS

SELECT c.Customer_ID,
       c.First_Name || ' ' || c.Last_Name AS Full_Name,
       l.Loan_ID,
       l.Loan_Amount,
       lp.Payment_ID,
       lp.Payment_Date,
       lp.Payment_Amount,
       lp.Remaining_Balance,
       lp.Payment_Status,
       NVL(lp.Late_Fee, 0) AS Late_Fee
FROM Customer c
JOIN Loan l
  ON l.Customer_ID = c.Customer_ID
JOIN Loan_Payment lp
  ON lp.Loan_ID = l.Loan_ID
 AND lp.Customer_ID = c.Customer_ID
WHERE c.Customer_ID = &target_customer_id
ORDER BY lp.Payment_Date, lp.Payment_ID;

PROMPT ===== Point 9 AFTER indexes - run 2 (record this) =====
SELECT c.Customer_ID,
       c.First_Name || ' ' || c.Last_Name AS Full_Name,
       l.Loan_ID,
       l.Loan_Amount,
       lp.Payment_ID,
       lp.Payment_Date,
       lp.Payment_Amount,
       lp.Remaining_Balance,
       lp.Payment_Status,
       NVL(lp.Late_Fee, 0) AS Late_Fee
FROM Customer c
JOIN Loan l
  ON l.Customer_ID = c.Customer_ID
JOIN Loan_Payment lp
  ON lp.Loan_ID = l.Loan_ID
 AND lp.Customer_ID = c.Customer_ID
WHERE c.Customer_ID = &target_customer_id
ORDER BY lp.Payment_Date, lp.Payment_ID;

SET AUTOTRACE OFF
SET FEEDBACK ON

PROMPT ===== Quota after point 9 indexes =====
SELECT tablespace_name,
       ROUND(bytes/1024/1024, 3) AS used_mb,
       ROUND(max_bytes/1024/1024, 3) AS quota_mb,
       ROUND((max_bytes-bytes)/1024/1024, 3) AS remaining_mb
FROM user_ts_quotas;

SPOOL OFF
SET TIMING OFF
WHENEVER SQLERROR CONTINUE
PROMPT Point 9 output saved in s2_09_loan_payments_output.log
