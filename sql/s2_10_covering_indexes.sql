-- Section 2, point 10: covering indexes for the late-loan report.
-- Run as HOMEWORKU after capturing the original and intermediate plans.
-- IDX_LOAN_CUSTOMER_COV from point 9 already covers the Loan columns.
SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 160
SET PAGESIZE 100
SET TRIMSPOOL ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL s2_10_covering_indexes_output.log
SHOW USER

PROMPT ===== Point 10: create covering indexes =====
-- Equality and range predicates come first. The remaining columns cover
-- the joins, the date comparison, and the MAX(Payment_Date) calculation.
CREATE INDEX idx_lp_late_report_cov
ON Loan_Payment (
    Payment_Status,
    Late_Fee,
    Loan_ID,
    Customer_ID,
    Payment_Date,
    Account_Cut_Off_Date
);

-- Covers the customer join and both parts of the displayed name.
CREATE INDEX idx_customer_name_cov
ON Customer (Customer_ID, First_Name, Last_Name);

PROMPT ===== Gather new index statistics =====
BEGIN
    DBMS_STATS.GATHER_INDEX_STATS(USER, 'IDX_LP_LATE_REPORT_COV');
    DBMS_STATS.GATHER_INDEX_STATS(USER, 'IDX_CUSTOMER_NAME_COV');
END;
/

PROMPT ===== Point 10 index definitions and sizes =====
COLUMN index_name FORMAT A25
COLUMN column_name FORMAT A25
COLUMN segment_name FORMAT A25

SELECT index_name, column_position, column_name
FROM user_ind_columns
WHERE index_name IN ('IDX_LP_LATE_REPORT_COV', 'IDX_CUSTOMER_NAME_COV')
ORDER BY index_name, column_position;

SELECT segment_name, ROUND(bytes / 1048576, 3) AS size_mb
FROM user_segments
WHERE segment_name IN ('IDX_LP_LATE_REPORT_COV', 'IDX_CUSTOMER_NAME_COV')
ORDER BY segment_name;

SPOOL OFF
WHENEVER SQLERROR CONTINUE
