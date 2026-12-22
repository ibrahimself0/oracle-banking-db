-- Section 2 - Point 7
-- Balance Increase Query Tests

SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100

PROMPT ===== INITIAL STATE =====

SELECT account_id, balance
FROM Account
WHERE account_id = 104;

SELECT COUNT(*) AS total_audit_records
FROM Audit_Log;

SAVEPOINT test_balance_increase;

PROMPT ===== TEST 1: INCREASE BY 15000 =====
-- Expected: Included in query result

UPDATE Account
SET balance = balance + 15000
WHERE account_id = 104;

@@s2_07_balance_increase.sql

PROMPT ===== TEST 2: INCREASE BY 10000 =====
-- Expected: New operation excluded

UPDATE Account
SET balance = balance + 10000
WHERE account_id = 104;

@@s2_07_balance_increase.sql

PROMPT ===== TEST 3: INCREASE BY 5000 =====
-- Expected: New operation excluded

UPDATE Account
SET balance = balance + 5000
WHERE account_id = 104;

@@s2_07_balance_increase.sql

PROMPT ===== TEST 4: DECREASE BY 15000 =====
-- Expected: New operation excluded

UPDATE Account
SET balance = balance - 15000
WHERE account_id = 104;

@@s2_07_balance_increase.sql

PROMPT ===== VERIFY AUDIT RECORDS =====

SELECT audit_id,
       table_name,
       operation_type,
       changed_by,
       operation_time
FROM Audit_Log
ORDER BY audit_id;

SELECT account_id, balance
FROM Account
WHERE account_id = 104;

PROMPT ===== ROLLBACK TEST DATA =====

ROLLBACK TO test_balance_increase;

PROMPT ===== FINAL STATE =====

SELECT account_id, balance
FROM Account
WHERE account_id = 104;

SELECT COUNT(*) AS total_audit_records
FROM Audit_Log;

@@s2_07_balance_increase.sql

PROMPT ===== END OF TESTS =====