-- =============================================================
-- s2_08_bitmap.sql  -  Section 2, point 8: Bitmap index candidates
-- Run as HOMEWORKU after 10_schema.sql and 11_seed.sql:
--     SQL> @s2_08_bitmap.sql
-- Output is saved in bitmap_output.log
--
-- Steps:
--   1) is the feature available in this Oracle edition?
--   2) gather statistics and measure the number of distinct values
--   3) try to build the bitmap indexes we chose
--   4) show the plan of a query that combines two bitmap indexes
--   5) drop the indexes again, so points 9 and 10 start from a clean schema
-- =============================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SPOOL bitmap_output.log
WHENEVER SQLERROR CONTINUE

-- ---------- 1) Is the bitmap index feature enabled?
-- Oracle 11g XE (like Standard Edition) returns FALSE: bitmap indexes
-- are an Enterprise Edition feature, CREATE BITMAP INDEX gives ORA-00439.
COLUMN parameter FORMAT A25
COLUMN value     FORMAT A8
SELECT parameter, value FROM v$option WHERE parameter = 'Bit-mapped indexes';
SELECT banner FROM v$version WHERE ROWNUM = 1;

-- ---------- 2) Statistics: how many distinct values does each column have?
EXEC DBMS_STATS.GATHER_SCHEMA_STATS(ownname => SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA'));

COLUMN table_name   FORMAT A18
COLUMN column_name  FORMAT A20
COLUMN category     FORMAT A30
SELECT s.table_name,
       s.column_name,
       s.num_distinct,
       t.num_rows,
       CASE
         WHEN s.column_name IN ('ACCOUNT_TYPE', 'CARD_TYPE', 'CARD_STATUS',
                                'APPROVAL_STATUS', 'PAYMENT_STATUS',
                                'TRANSACTION_TYPE', 'POSITION', 'BRANCH_ID')
           THEN 'LOW cardinality (candidate)'
         ELSE 'HIGH cardinality (B-tree)'
       END AS category
FROM all_tab_col_statistics s
JOIN all_tables t
  ON t.owner = s.owner AND t.table_name = s.table_name
WHERE s.owner = SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')
  AND (s.table_name, s.column_name) IN (
        ('ACCOUNT',      'ACCOUNT_TYPE'),
        ('ACCOUNT',      'BRANCH_ID'),
        ('CARD',         'CARD_TYPE'),
        ('CARD',         'CARD_STATUS'),
        ('LOAN',         'APPROVAL_STATUS'),
        ('LOAN_PAYMENT', 'PAYMENT_STATUS'),
        ('TRANSACTIONS', 'TRANSACTION_TYPE'),
        ('EMPLOYEE',     'POSITION'),
        -- for comparison: columns that must NOT get a bitmap index
        ('ACCOUNT',      'ACCOUNT_NUMBER'),
        ('ACCOUNT',      'BALANCE'),
        ('CARD',         'CARD_NUMBER'),
        ('CUSTOMER',     'EMAIL'),
        ('TRANSACTIONS', 'AMOUNT'),
        ('TRANSACTIONS', 'TRANSACTION_DATE'))
ORDER BY category DESC, s.num_distinct;

-- ---------- 3) Build the bitmap indexes we recommend
-- On XE every statement below fails with ORA-00439 (feature not enabled).
-- On Enterprise Edition they are created normally.
CREATE BITMAP INDEX bix_account_type      ON Account  (Account_Type);
CREATE BITMAP INDEX bix_account_branch    ON Account  (Branch_ID);
CREATE BITMAP INDEX bix_card_type         ON Card     (Card_Type);
CREATE BITMAP INDEX bix_card_status       ON Card     (Card_Status);
CREATE BITMAP INDEX bix_loan_status       ON Loan     (Approval_Status);
CREATE BITMAP INDEX bix_employee_position ON Employee (Position);

COLUMN index_name FORMAT A25
SELECT index_name, index_type, table_name
FROM user_indexes
WHERE index_type = 'BITMAP';

-- ---------- 4) Plan of a query that combines two low-cardinality conditions
-- On Enterprise Edition the plan shows BITMAP AND + BITMAP CONVERSION COUNT
-- (the two bitmaps are combined with a bitwise AND, the table is not read).
-- On XE the indexes do not exist, so the plan has no BITMAP operation at all
-- (the optimizer falls back to the B-tree index of the primary key).
EXPLAIN PLAN FOR
SELECT /*+ INDEX_COMBINE(c) */ COUNT(*)
FROM Card c
WHERE c.Card_Type = 'DEBIT'
  AND c.Card_Status = 'ACTIVE';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, NULL, 'BASIC'));

-- ---------- 5) Drop the indexes again (keeps points 9 and 10 "before" plans clean)
DROP INDEX bix_account_type;
DROP INDEX bix_account_branch;
DROP INDEX bix_card_type;
DROP INDEX bix_card_status;
DROP INDEX bix_loan_status;
DROP INDEX bix_employee_position;

SPOOL OFF
SET ECHO OFF
PROMPT Done. Output saved in bitmap_output.log
