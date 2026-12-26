-- =====================================================
-- Section 2 - Point 4
-- Loan Payment Trigger Tests
-- Oracle Database 11g
-- Run as HOMEWORKU
-- =====================================================

SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100

SHOW USER

-- =====================================================
-- Test 1: Successful loan payment
-- Expected remaining balance: 16500
-- Expected account balance: 20500
-- =====================================================

PROMPT ===== TEST 1: Successful payment =====

SAVEPOINT test_payment;

INSERT INTO Loan_Payment (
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
    1000, 2, 3, 104,
    DATE '2026-12-20',
    500, 'ON_TIME', 0,
    DATE '2026-12-25'
);

SELECT payment_id, payment_amount, remaining_balance
FROM Loan_Payment
WHERE payment_id = 1000;

SELECT account_id, balance
FROM Account
WHERE account_id = 104;

ROLLBACK TO test_payment;


-- =====================================================
-- Test 2: Insufficient account balance
-- Expected error: ORA-20006
-- =====================================================

PROMPT ===== TEST 2: Insufficient balance =====

SAVEPOINT test_insufficient;

UPDATE Account
SET balance = 300
WHERE account_id = 107;

INSERT INTO Loan_Payment (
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
    1000, 4, 6, 107,
    DATE '2026-12-20',
    500, 'ON_TIME', 0,
    DATE '2026-12-25'
);

SELECT payment_id
FROM Loan_Payment
WHERE payment_id = 1000;

SELECT account_id, balance
FROM Account
WHERE account_id = 107;

ROLLBACK TO test_insufficient;


-- =====================================================
-- Test 3: Payment exceeds remaining loan balance
-- Expected error: ORA-20005
-- =====================================================

PROMPT ===== TEST 3: Overpayment =====

SAVEPOINT test_overpayment;

INSERT INTO Loan_Payment (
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
    1000, 4, 6, 107,
    DATE '2026-12-20',
    5500, 'ON_TIME', 0,
    DATE '2026-12-25'
);

SELECT payment_id
FROM Loan_Payment
WHERE payment_id = 1000;

SELECT account_id, balance
FROM Account
WHERE account_id = 107;

ROLLBACK TO test_overpayment;


-- =====================================================
-- Test 4: Account does not belong to customer
-- Expected error: ORA-20003
-- =====================================================

PROMPT ===== TEST 4: Wrong account =====

SAVEPOINT test_wrong_account;

INSERT INTO Loan_Payment (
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
    1000, 4, 6, 104,
    DATE '2026-12-20',
    500, 'ON_TIME', 0,
    DATE '2026-12-25'
);

SELECT payment_id
FROM Loan_Payment
WHERE payment_id = 1000;

SELECT account_id, balance
FROM Account
WHERE account_id = 104;

ROLLBACK TO test_wrong_account;


-- =====================================================
-- Test 5: Loan is not approved
-- Expected error: ORA-20001
-- =====================================================

PROMPT ===== TEST 5: Pending loan =====

SAVEPOINT test_pending_loan;

INSERT INTO Loan_Payment (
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
SELECT
    1000,
    l.loan_id,
    l.customer_id,
    ca.account_id,
    DATE '2026-12-20',
    100,
    'ON_TIME',
    0,
    DATE '2026-12-25'
FROM Loan l
JOIN Customer_Account ca
    ON l.customer_id = ca.customer_id
JOIN Account a
    ON ca.account_id = a.account_id
WHERE l.loan_id = 5
    AND a.balance >= 100
    AND ROWNUM = 1;

SELECT payment_id
FROM Loan_Payment
WHERE payment_id = 1000;

ROLLBACK TO test_pending_loan;


-- =====================================================
-- Test 6: Multiple payments in one INSERT
-- Expected remaining balances: 16500, 16000
-- Expected account balance: 20000
-- =====================================================

PROMPT ===== TEST 6: Multiple payments =====

SAVEPOINT test_multiple_payments;

INSERT INTO Loan_Payment (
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
SELECT
    1000 + LEVEL - 1,
    2,
    3,
    104,
    DATE '2026-12-20' + LEVEL - 1,
    500,
    'ON_TIME',
    0,
    DATE '2026-12-25'
FROM dual
CONNECT BY LEVEL <= 2;

SELECT payment_id,
       payment_amount,
       remaining_balance
FROM Loan_Payment
WHERE payment_id IN (1000, 1001)
ORDER BY payment_id;

SELECT account_id, balance
FROM Account
WHERE account_id = 104;

ROLLBACK TO test_multiple_payments;


-- =====================================================
-- Final verification
-- Original data must remain unchanged
-- =====================================================

PROMPT ===== FINAL VERIFICATION =====

-- Expected: 0

SELECT COUNT(*) AS test_payments
FROM Loan_Payment
WHERE payment_id IN (1000, 1001);

-- Expected: 13 after Base Seed alone, 80013 after the full project installation.

SELECT COUNT(*) AS total_payments
FROM Loan_Payment;

-- Expected: 104 = 21000, 107 = 6100

SELECT account_id, balance
FROM Account
WHERE account_id IN (104, 107)
ORDER BY account_id;

PROMPT ===== END OF TESTS =====
