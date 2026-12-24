-- =============================================================
-- s2_09_10_before_indexes_stats.sql
-- Actual execution statistics for Section 2, points 9 and 10.
-- Run AFTER the baseline EXPLAIN PLAN file and BEFORE all new indexes.
-- Requires the PLUSTRACE role.
--
-- Each query is executed twice. The first execution warms the cache;
-- the second execution is the repeatable measurement used for comparison.
-- =============================================================
SET ECHO OFF
SET VERIFY OFF
SET FEEDBACK OFF
SET LINESIZE 220
SET PAGESIZE 100
SET ARRAYSIZE 100
SET TIMING ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL s2_09_10_before_indexes_stats.log

SHOW USER
DEFINE target_customer_id = 100000
SET AUTOTRACE TRACEONLY STATISTICS

PROMPT ===== Point 9 BEFORE indexes - run 1 (cache warm-up) =====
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

PROMPT ===== Point 9 BEFORE indexes - run 2 (record this) =====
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

PROMPT ===== Point 10 BEFORE indexes - run 1 (cache warm-up) =====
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

PROMPT ===== Point 10 BEFORE indexes - run 2 (record this) =====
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

SET AUTOTRACE OFF
SET TIMING OFF
SET FEEDBACK ON
SPOOL OFF
WHENEVER SQLERROR CONTINUE
PROMPT Actual pre-index statistics saved in s2_09_10_before_indexes_stats.log
