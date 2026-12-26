-- Section 2 - Point 7
-- Find account balance increases greater than 10000

SET LINESIZE 200
SET PAGESIZE 100

COLUMN changed_by FORMAT A15

WITH balance_data AS (
    SELECT
        audit_id,
        changed_by,
        operation_time,

        TO_NUMBER(
            REGEXP_SUBSTR(
                new_data,
                '"account_id":([0-9]+)',
                1, 1, NULL, 1
            )
        ) AS account_id,

        TO_NUMBER(
            REGEXP_SUBSTR(
                old_data,
                '"balance":(-?[0-9]+(\.[0-9]+)?)',
                1, 1, NULL, 1
            ),
            '999999999999999999D999999999',
            'NLS_NUMERIC_CHARACTERS=''.,'''
        ) AS old_balance,

        TO_NUMBER(
            REGEXP_SUBSTR(
                new_data,
                '"balance":(-?[0-9]+(\.[0-9]+)?)',
                1, 1, NULL, 1
            ),
            '999999999999999999D999999999',
            'NLS_NUMERIC_CHARACTERS=''.,'''
        ) AS new_balance

    FROM Audit_Log
    WHERE table_name = 'ACCOUNT'
      AND operation_type = 'UPDATE'
)
SELECT
    audit_id,
    account_id,
    old_balance,
    new_balance,
    new_balance - old_balance AS balance_increase,
    changed_by,
    operation_time
FROM balance_data
WHERE new_balance - old_balance > 10000
ORDER BY operation_time, audit_id;