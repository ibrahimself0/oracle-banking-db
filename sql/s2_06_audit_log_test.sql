-- Section 2 - Point 6
-- Audit Log Tests

SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100
SET LONG 10000

SHOW USER

COLUMN table_name FORMAT A15
COLUMN operation_type FORMAT A12
COLUMN changed_by FORMAT A15
COLUMN old_data FORMAT A100
COLUMN new_data FORMAT A100

-- =========================================
-- Test 1: JSON helper functions
-- =========================================

PROMPT ===== TEST 1: JSON FUNCTIONS =====

SELECT audit_json_string('CURRENT') AS result
FROM dual;

SELECT audit_json_string('Account "VIP"') AS result
FROM dual;

SELECT audit_json_string(NULL) AS result
FROM dual;

SELECT audit_json_number(21000) AS result
FROM dual;

SELECT audit_json_number(1500.75) AS result
FROM dual;

SELECT audit_json_number(-500) AS result
FROM dual;

SELECT audit_json_number(NULL) AS result
FROM dual;

SELECT audit_account_json(
    account_id,
    account_number,
    account_type,
    balance,
    opening_date,
    branch_id
) AS account_json
FROM Account
WHERE account_id = 104;


-- =========================================
-- Test 2: General audit procedure
-- =========================================

PROMPT ===== TEST 2: AUDIT PROCEDURE =====

SAVEPOINT test_audit_procedure;

BEGIN
    write_audit_log(
        'Account',
        'UPDATE',
        '{"account_id":104,"balance":21000}',
        '{"account_id":104,"balance":21500}'
    );
END;
/

SELECT audit_id,
       table_name,
       operation_type,
       changed_by,
       operation_time
FROM Audit_Log
ORDER BY audit_id;

SELECT old_data, new_data
FROM Audit_Log
ORDER BY audit_id;

ROLLBACK TO test_audit_procedure;


-- =========================================
-- Test 3: Automatic UPDATE auditing
-- Expected old balance: 21000
-- Expected new balance: 21500
-- =========================================

PROMPT ===== TEST 3: UPDATE AUDIT =====

SAVEPOINT test_audit_update;

UPDATE Account
SET balance = balance + 500
WHERE account_id = 104;

SELECT account_id, balance
FROM Account
WHERE account_id = 104;

SELECT audit_id,
       table_name,
       operation_type,
       changed_by,
       operation_time
FROM Audit_Log
ORDER BY audit_id;

SELECT old_data
FROM Audit_Log
ORDER BY audit_id;

SELECT new_data
FROM Audit_Log
ORDER BY audit_id;

ROLLBACK TO test_audit_update;


-- =========================================
-- Test 4: Automatic INSERT auditing
-- Expected OLD_DATA: NULL
-- Expected NEW_DATA: Account JSON
-- =========================================

PROMPT ===== TEST 4: INSERT AUDIT =====

SAVEPOINT test_audit_insert;

INSERT INTO Account (
    account_id,
    account_number,
    account_type,
    balance,
    opening_date,
    branch_id
)
VALUES (
    1000,
    'ACC-0001000',
    'SAVINGS',
    5000,
    DATE '2026-12-21',
    1
);

SELECT *
FROM Account
WHERE account_id = 1000;

SELECT audit_id,
       table_name,
       operation_type,
       changed_by,
       operation_time
FROM Audit_Log
ORDER BY audit_id;

SELECT old_data
FROM Audit_Log
WHERE operation_type = 'INSERT';

SELECT new_data
FROM Audit_Log
WHERE operation_type = 'INSERT';


-- =========================================
-- Test 5: Automatic DELETE auditing
-- Expected OLD_DATA: Account JSON
-- Expected NEW_DATA: NULL
-- =========================================

PROMPT ===== TEST 5: DELETE AUDIT =====

DELETE FROM Account
WHERE account_id = 1000;

SELECT *
FROM Account
WHERE account_id = 1000;

SELECT audit_id,
       table_name,
       operation_type,
       changed_by,
       operation_time
FROM Audit_Log
ORDER BY audit_id;

SELECT old_data
FROM Audit_Log
WHERE operation_type = 'DELETE';

SELECT new_data
FROM Audit_Log
WHERE operation_type = 'DELETE';

ROLLBACK TO test_audit_insert;


-- =========================================
-- Test 6: Integration with loan payments
-- Expected remaining balance: 16500
-- Expected account balance: 20500
-- Expected audit operation: UPDATE
-- =========================================

PROMPT ===== TEST 6: INTEGRATION TEST =====

SAVEPOINT test_audit_integration;

INSERT INTO Loan_Payment (
    payment_id,
    loan_id,
    customer_id,
    account_id,
    payment_date,
    payment_amount,
    payment_status,
    late_fee,
    cut_off_date
)
VALUES (
    1000,
    3,
    5,
    104,
    DATE '2026-12-20',
    500,
    'ON_TIME',
    0,
    DATE '2026-12-25'
);

SELECT payment_id,
       payment_amount,
       remaining_balance
FROM Loan_Payment
WHERE payment_id = 1000;

SELECT account_id, balance
FROM Account
WHERE account_id = 104;

SELECT audit_id,
       table_name,
       operation_type,
       changed_by,
       operation_time
FROM Audit_Log
ORDER BY audit_id;

SELECT old_data
FROM Audit_Log
ORDER BY audit_id;

SELECT new_data
FROM Audit_Log
ORDER BY audit_id;

ROLLBACK TO test_audit_integration;


-- =========================================
-- Final verification
-- =========================================

PROMPT ===== FINAL VERIFICATION =====

SELECT COUNT(*) AS total_audit_records
FROM Audit_Log;

SELECT COUNT(*) AS total_accounts
FROM Account;

SELECT COUNT(*) AS total_payments
FROM Loan_Payment;

SELECT COUNT(*) AS test_accounts
FROM Account
WHERE account_id = 1000;

SELECT COUNT(*) AS test_payments
FROM Loan_Payment
WHERE payment_id = 1000;

SELECT account_id, balance
FROM Account
WHERE account_id IN (104, 107)
ORDER BY account_id;

SELECT trigger_name, status
FROM user_triggers
WHERE trigger_name IN (
    'TRG_LOAN_PAYMENT',
    'TRG_VW_LOAN_PAYMENTS',
    'TRG_AUDIT_ACCOUNT'
);

PROMPT ===== END OF TESTS =====