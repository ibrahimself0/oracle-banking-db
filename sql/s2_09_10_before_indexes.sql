-- =============================================================
-- s2_09_10_before_indexes.sql
-- Baseline EXPLAIN PLAN output for Section 2, points 9 and 10.
--
-- IMPORTANT:
--   Run this file after 12_bulk_seed.sql and BEFORE creating any
--   performance indexes for either point 9 or point 10.
--
-- Run as HOMEWORKU:
--   SQL> @sql\s2_09_10_before_indexes.sql
-- =============================================================
SET ECHO OFF
SET VERIFY OFF
SET FEEDBACK ON
SET LINESIZE 220
SET PAGESIZE 200
SET LONG 100000
SET LONGCHUNKSIZE 100000
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL s2_09_10_before_indexes_output.log

SHOW USER
DEFINE target_customer_id = 100000

PROMPT ===== Proof: indexes that exist before points 9 and 10 =====
COLUMN table_name FORMAT A20
COLUMN index_name FORMAT A30
SELECT table_name, index_name, uniqueness
FROM user_indexes
WHERE table_name IN ('CUSTOMER', 'LOAN', 'LOAN_PAYMENT')
ORDER BY table_name, index_name;

-- Remove only older plan rows with our own statement IDs.
DELETE FROM plan_table
WHERE statement_id IN ('S2_09_BEFORE', 'S2_10_BEFORE');
COMMIT;

PROMPT ===== Point 9 query: loan payments for one customer =====
PROMPT Target Customer_ID = &target_customer_id

EXPLAIN PLAN
SET STATEMENT_ID = 'S2_09_BEFORE'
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
        'S2_09_BEFORE',
        'TYPICAL +ALIAS +BYTES'
    )
);

PROMPT ===== Point 10 query: daily late-loan summary =====

EXPLAIN PLAN
SET STATEMENT_ID = 'S2_10_BEFORE'
FOR
SELECT c.Customer_ID,
       c.First_Name || ' ' || c.Last_Name AS Full_Name,
       l.Loan_ID,
       l.Loan_Amount,
       COUNT(*) AS Late_Payment_Count,
       SUM(lp.Late_Fee) AS Total_Late_Fees,
       MAX(lp.Payment_Date) AS Last_Late_Payment_Date
FROM Loan_Payment lp
JOIN Loan l
  ON l.Loan_ID = lp.Loan_ID
 AND l.Customer_ID = lp.Customer_ID
JOIN Customer c
  ON c.Customer_ID = l.Customer_ID
WHERE lp.Payment_Status = 'LATE'
  AND lp.Late_Fee > 0
  AND lp.Payment_Date > lp.Account_Cut_Off_Date
GROUP BY c.Customer_ID,
         c.First_Name,
         c.Last_Name,
         l.Loan_ID,
         l.Loan_Amount
ORDER BY Total_Late_Fees DESC, l.Loan_ID;

SELECT plan_table_output
FROM TABLE(
    DBMS_XPLAN.DISPLAY(
        'PLAN_TABLE',
        'S2_10_BEFORE',
        'TYPICAL +ALIAS +BYTES'
    )
);

SPOOL OFF
WHENEVER SQLERROR CONTINUE
PROMPT Baseline plans saved in s2_09_10_before_indexes_output.log
