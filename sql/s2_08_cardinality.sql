-- Point 8 on 11g XE: compare distinct counts after the bulk statistics gather.
-- The optional bitmap creation experiment is in the manual appendix only.
SPOOL bitmap_candidates.log CREATE
PROMPT ===== Point 8: candidate columns on XE (no bitmap DDL) =====
COLUMN table_name FORMAT A20
COLUMN column_name FORMAT A22
SELECT c.table_name, c.column_name, c.num_distinct, t.num_rows,
       ROUND(100 * c.num_distinct / NULLIF(t.num_rows, 0), 2) AS distinct_pct
FROM user_tab_columns c
JOIN user_tables t ON t.table_name = c.table_name
WHERE (c.table_name, c.column_name) IN (
    ('ACCOUNT', 'ACCOUNT_TYPE'), ('ACCOUNT', 'BRANCH_ID'), ('ACCOUNT', 'ACCOUNT_NUMBER'),
    ('ACCOUNT', 'BALANCE'), ('CARD', 'CARD_TYPE'), ('CARD', 'CARD_STATUS'),
    ('CARD', 'CARD_NUMBER'), ('LOAN', 'APPROVAL_STATUS'), ('LOAN_PAYMENT', 'PAYMENT_STATUS'),
    ('EMPLOYEE', 'POSITION'), ('TRANSACTIONS', 'TRANSACTION_TYPE'), ('TRANSACTIONS', 'AMOUNT'),
    ('TRANSACTIONS', 'TRANSACTION_DATE'), ('CUSTOMER', 'EMAIL')
)
ORDER BY c.num_distinct, c.table_name, c.column_name;
CLEAR COLUMNS
SPOOL OFF
