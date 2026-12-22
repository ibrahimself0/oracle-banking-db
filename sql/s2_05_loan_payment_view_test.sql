-- =========================================================
-- Section 2 - Point 5
-- Complex View and INSTEAD OF Trigger Tests
-- Run as HOMEWORKU
-- Requires: s2_04_loan_payment.sql
--           s2_05_loan_payment_view.sql
-- =========================================================

SET ECHO OFF
SET LINESIZE 200
SET PAGESIZE 100

WHENEVER SQLERROR CONTINUE NONE

SHOW USER

-- =========================================================
-- Test 1: Successful payment through the view
-- Expected remaining balance: 16500
-- Expected account balance: 20500
-- =========================================================

PROMPT ===== TEST 1: Successful payment through view =====

SAVEPOINT test_view_payment;

INSERT INTO vw_loan_payments (
    payment_id,
    loan_id,
    customer_id,
    account_id,
    payment_date,
    payment_amount,
    payment_status,
    late_fee,
    account_cut_off_date
)
VALUES (
    1000,
    2,
    3,
    104,
    DATE '2026-12-20',
    500,
    'ON_TIME',
    0,
    DATE '2026-12-25'
);

-- Verify the real table
SELECT payment_id,
       payment_amount,
       remaining_balance
FROM Loan_Payment
WHERE payment_id = 1000;

-- Verify the view
SELECT payment_id,
       payment_amount,
       remaining_balance
FROM vw_loan_payments
WHERE payment_id = 1000;

-- Verify account balance
SELECT account_id, balance
FROM Account
WHERE account_id = 104;

ROLLBACK TO test_view_payment;

-- Verify rollback
SELECT COUNT(*) AS test_payments
FROM Loan_Payment
WHERE payment_id = 1000;

SELECT account_id, balance
FROM Account
WHERE account_id = 104;


-- =========================================================
-- Test 2: Payment exceeds remaining loan
-- Expected error: ORA-20005
-- =========================================================

PROMPT ===== TEST 2: Payment exceeds remaining loan =====

SAVEPOINT test_view_overpayment;

INSERT INTO vw_loan_payments (
    payment_id,
    loan_id,
    customer_id,
    account_id,
    payment_date,
    payment_amount,
    payment_status,
    late_fee,
    account_cut_off_date
)
VALUES (
    1000,
    4,
    6,
    107,
    DATE '2026-12-20',
    5500,
    'ON_TIME',
    0,
    DATE '2026-12-25'
);

SELECT payment_id
FROM Loan_Payment
WHERE payment_id = 1000;

SELECT payment_id
FROM vw_loan_payments
WHERE payment_id = 1000;

SELECT account_id, balance
FROM Account
WHERE account_id = 107;

ROLLBACK TO test_view_overpayment;


-- =========================================================
-- Test 3: Insufficient account balance
-- Expected error: ORA-20006
-- =========================================================

PROMPT ===== TEST 3: Insufficient account balance =====

SAVEPOINT test_view_insufficient;

UPDATE Account
SET balance = 300
WHERE account_id = 107;

INSERT INTO vw_loan_payments (
    payment_id,
    loan_id,
    customer_id,
    account_id,
    payment_date,
    payment_amount,
    payment_status,
    late_fee,
    account_cut_off_date
)
VALUES (
    1000,
    4,
    6,
    107,
    DATE '2026-12-20',
    500,
    'ON_TIME',
    0,
    DATE '2026-12-25'
);

SELECT payment_id
FROM Loan_Payment
WHERE payment_id = 1000;

SELECT payment_id
FROM vw_loan_payments
WHERE payment_id = 1000;

SELECT account_id, balance
FROM Account
WHERE account_id = 107;

ROLLBACK TO test_view_insufficient;

SELECT account_id, balance
FROM Account
WHERE account_id = 107;


-- =========================================================
-- Test 4: Account does not belong to customer
-- Expected error: ORA-20003
-- =========================================================

PROMPT ===== TEST 4: Account does not belong to customer =====

SAVEPOINT test_view_wrong_account;

INSERT INTO vw_loan_payments (
    payment_id,
    loan_id,
    customer_id,
    account_id,
    payment_date,
    payment_amount,
    payment_status,
    late_fee,
    account_cut_off_date
)
VALUES (
    1000,
    4,
    6,
    104,
    DATE '2026-12-20',
    500,
    'ON_TIME',
    0,
    DATE '2026-12-25'
);

SELECT payment_id
FROM Loan_Payment
WHERE payment_id = 1000;

SELECT payment_id
FROM vw_loan_payments
WHERE payment_id = 1000;

SELECT account_id, balance
FROM Account
WHERE account_id = 104;

ROLLBACK TO test_view_wrong_account;


-- =========================================================
-- Final verification
-- =========================================================

PROMPT ===== FINAL VERIFICATION =====

SELECT COUNT(*) AS test_payments
FROM Loan_Payment
WHERE payment_id = 1000;

SELECT COUNT(*) AS total_payments
FROM Loan_Payment;

SELECT COUNT(*) AS total_view_rows
FROM vw_loan_payments;

SELECT account_id, balance
FROM Account
WHERE account_id IN (104, 107)
ORDER BY account_id;

SELECT trigger_name, status
FROM user_triggers
WHERE trigger_name IN (
    'TRG_LOAN_PAYMENT',
    'TRG_VW_LOAN_PAYMENTS'
)
ORDER BY trigger_name;

PROMPT ===== END OF TESTS =====