-- Section 2, point 10: run the same report at each benchmark stage.
-- Run in SQL*Plus as HOMEWORKU with PLUSTRACE and a spare session slot.
-- From the project root:
--   @sql/s2_10_late_loan_report.sql after_s2_09
--   @sql/s2_10_late_loan_report.sql after_s2_10
SET ECHO OFF
SET DEFINE ON
SET VERIFY OFF
SET FEEDBACK ON
SET LINESIZE 220
SET PAGESIZE 200
SET ARRAYSIZE 100
SET TRIMSPOOL ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

DEFINE report_stage = &1
SPOOL s2_10_&report_stage..log
SHOW USER

ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD HH24:MI:SS';

PROMPT ===== Point 10 stage: &report_stage =====
COLUMN table_name FORMAT A20
COLUMN index_name FORMAT A30
COLUMN tablespace_name FORMAT A15
SELECT table_name, index_name, visibility
FROM user_indexes
WHERE table_name IN ('CUSTOMER', 'LOAN', 'LOAN_PAYMENT')
ORDER BY table_name, index_name;

SELECT tablespace_name,
       ROUND(bytes / 1048576, 3) AS used_mb,
       ROUND((max_bytes - bytes) / 1048576, 3) AS remaining_mb
FROM user_ts_quotas
WHERE tablespace_name = 'HOMEWORKTS';

PROMPT ===== Estimated execution plan =====
EXPLAIN PLAN FOR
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
FROM TABLE(DBMS_XPLAN.DISPLAY('PLAN_TABLE', NULL, 'TYPICAL +ALIAS +BYTES'));

PROMPT ===== Run 1: cache warm-up =====
SET FEEDBACK OFF
SET TIMING ON
SET AUTOTRACE TRACEONLY STATISTICS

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

PROMPT ===== Run 2: recorded execution statistics =====
/

SET AUTOTRACE OFF
SET TIMING OFF

-- Spool the full report with stable formatting for an ordered comparison.
-- Slash re-executes the unchanged SELECT from the SQL buffer.
SET TERMOUT OFF
SET PAGESIZE 0
SET HEADING OFF
SET COLSEP '|'
COLUMN customer_id FORMAT 9999999999
COLUMN full_name FORMAT A101
COLUMN loan_id FORMAT 9999999999
COLUMN loan_amount FORMAT 9999999999990.00
COLUMN late_payment_count FORMAT 9999999999
COLUMN total_late_fees FORMAT 9999999999999999990.00
COLUMN last_late_payment_date FORMAT A19
PROMPT ===== BEGIN REPORT ROWS =====
/
PROMPT ===== END REPORT ROWS =====
SET TERMOUT ON
SPOOL OFF

CLEAR COLUMNS
SET COLSEP ' '
SET PAGESIZE 100
SET HEADING ON
SET FEEDBACK ON
WHENEVER SQLERROR CONTINUE
UNDEFINE report_stage
