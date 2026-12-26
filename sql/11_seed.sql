-- =============================================================
-- 11_seed.sql  -  base test data for the bank schema
-- Run as HOMEWORKU after 10_schema.sql:
--     sqlplus homeworku/homework123
--     SQL> @11_seed.sql
-- To reload: @11_seed_clear.sql then @11_seed.sql
--
-- Conventions (see design/schema_design.md):
--   * all base IDs < 1000. Transactions also reserves 100000..100999 for Bulk Seed.
--   * Account IDs are 101..110 (101 and 102 are used by Section 2, point 11)
--   * Ownership_Share is a percentage, total = 100 per account
--   * Account.Balance is the CURRENT balance (a snapshot); the rows in
--     Transactions are sample history, not a full ledger of that balance
--   * Remaining_Balance = Loan_Amount - sum of payments up to that payment
-- =============================================================
SET ECHO OFF
SET DEFINE OFF
SET FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SPOOL seed_output.log CREATE
SHOW USER

-- -------------------------------------------------------------
-- Branch  (branch 3 has no accounts and no employees: allowed by the ERD)
-- -------------------------------------------------------------
INSERT INTO Branch VALUES (1, 'DAM-01', 'Damascus - Mazzeh Highway',   '011-6110001');
INSERT INTO Branch VALUES (2, 'ALP-01', 'Aleppo - Al Aziziyah',         '021-2110002');
INSERT INTO Branch VALUES (3, 'HMS-01', 'Homs - Al Hamra Street',       '031-2110003');

-- -------------------------------------------------------------
-- Customer
-- -------------------------------------------------------------
INSERT INTO Customer VALUES (1, 'Ahmad',  'Haddad',  DATE '1985-04-12', 'Damascus - Mazzeh',   '0933000001', 'ahmad.haddad@mail.com');
INSERT INTO Customer VALUES (2, 'Lina',   'Khoury',  DATE '1990-09-03', 'Damascus - Malki',    '0933000002', 'lina.khoury@mail.com');
INSERT INTO Customer VALUES (3, 'Omar',   'Saleh',   DATE '1978-01-25', 'Damascus - Abu Rummaneh', '0933000003', 'omar.saleh@mail.com');
INSERT INTO Customer VALUES (4, 'Rana',   'Saleh',   DATE '1982-06-30', 'Damascus - Abu Rummaneh', '0933000004', 'rana.saleh@mail.com');
INSERT INTO Customer VALUES (5, 'Khaled', 'Ibrahim', DATE '1975-11-17', 'Aleppo - Al Jamiliyah', '0944000005', 'khaled.ibrahim@mail.com');
INSERT INTO Customer VALUES (6, 'Maya',   'Ibrahim', DATE '1988-02-08', 'Aleppo - Al Jamiliyah', '0944000006', 'maya.ibrahim@mail.com');
INSERT INTO Customer VALUES (7, 'Samer',  'Nasser',  DATE '1993-07-21', 'Aleppo - Al Shahba',  '0944000007', 'samer.nasser@mail.com');
INSERT INTO Customer VALUES (8, 'Huda',   'Mansour', DATE '2000-12-05', 'Damascus - Kafr Souseh', '0933000008', 'huda.mansour@mail.com');

-- -------------------------------------------------------------
-- External_Customer  (customer 3 has no transactions: allowed)
-- -------------------------------------------------------------
INSERT INTO External_Customer VALUES (1, 'Fadi',  'Azar',   'Commercial Bank of Syria', 'SY21CBS00000000000000001234', '000001234');
INSERT INTO External_Customer VALUES (2, 'Nour',  'Hamdan', 'Bank Audi Syria',          'SY45BAS00000000000000005678', '000005678');
INSERT INTO External_Customer VALUES (3, 'Tarek', 'Yousef', 'Byblos Bank Syria',        'SY67BBS00000000000000009012', '000009012');

-- -------------------------------------------------------------
-- Employee
-- -------------------------------------------------------------
INSERT INTO Employee VALUES (1, 'Rami',   'Darwish', 'MANAGER',      1);
INSERT INTO Employee VALUES (2, 'Dana',   'Haddad',  'TELLER',       1);
INSERT INTO Employee VALUES (3, 'Yazan',  'Kassem',  'TELLER',       1);
INSERT INTO Employee VALUES (4, 'Salma',  'Rahal',   'LOAN_OFFICER', 1);
INSERT INTO Employee VALUES (5, 'Majd',   'Sabbagh', 'MANAGER',      2);
INSERT INTO Employee VALUES (6, 'Hiba',   'Najjar',  'TELLER',       2);
INSERT INTO Employee VALUES (7, 'George', 'Atallah', 'CLERK',        2);

-- -------------------------------------------------------------
-- Account  (101, 102 = accounts of Section 2 point 11)
-- -------------------------------------------------------------
INSERT INTO Account VALUES (101, 'ACC-0000101', 'CURRENT',  12500.00, DATE '2024-03-10', 1);
INSERT INTO Account VALUES (102, 'ACC-0000102', 'CURRENT',   4800.00, DATE '2024-05-22', 1);
INSERT INTO Account VALUES (103, 'ACC-0000103', 'SAVINGS',  18250.00, DATE '2023-11-02', 1);
INSERT INTO Account VALUES (104, 'ACC-0000104', 'CURRENT',  21000.00, DATE '2024-01-15', 1);
INSERT INTO Account VALUES (105, 'ACC-0000105', 'SAVINGS',   9600.00, DATE '2023-06-18', 1);
INSERT INTO Account VALUES (106, 'ACC-0000106', 'CURRENT',  13450.00, DATE '2024-08-01', 1);
INSERT INTO Account VALUES (107, 'ACC-0000107', 'CURRENT',   6100.00, DATE '2024-02-27', 2);
INSERT INTO Account VALUES (108, 'ACC-0000108', 'SAVINGS', 147500.00, DATE '2022-09-09', 2);
INSERT INTO Account VALUES (109, 'ACC-0000109', 'SAVINGS',    500.00, DATE '2026-10-01', 2);
INSERT INTO Account VALUES (110, 'ACC-0000110', 'CURRENT',   9500.00, DATE '2025-04-04', 2);

-- -------------------------------------------------------------
-- Customer_Account  (shares are % and add up to 100 per account)
--   103 shared 60/40 (Omar/Rana), 105 shared 50/50 (Khaled/Maya),
--   110 shared 70/30 (Ahmad/Samer); Omar, Khaled, Ahmad own 2 accounts
-- -------------------------------------------------------------
INSERT INTO Customer_Account VALUES (1, 101, 100);
INSERT INTO Customer_Account VALUES (2, 102, 100);
INSERT INTO Customer_Account VALUES (3, 103,  60);
INSERT INTO Customer_Account VALUES (4, 103,  40);
INSERT INTO Customer_Account VALUES (3, 104, 100);
INSERT INTO Customer_Account VALUES (5, 105,  50);
INSERT INTO Customer_Account VALUES (6, 105,  50);
INSERT INTO Customer_Account VALUES (5, 106, 100);
INSERT INTO Customer_Account VALUES (6, 107, 100);
INSERT INTO Customer_Account VALUES (7, 108, 100);
INSERT INTO Customer_Account VALUES (8, 109, 100);
INSERT INTO Customer_Account VALUES (1, 110,  70);
INSERT INTO Customer_Account VALUES (7, 110,  30);

-- -------------------------------------------------------------
-- Card  (columns: id, number, type, expiry, cvv, issue, status, account, customer)
--   card 4 = BLOCKED, card 5 = EXPIRED  (for Section 2 point 3)
-- -------------------------------------------------------------
INSERT INTO Card VALUES (1, '4000123400000001', 'DEBIT',  DATE '2029-05-31', '123', DATE '2025-05-01', 'ACTIVE',  101, 1);
INSERT INTO Card VALUES (2, '4000123400000002', 'DEBIT',  DATE '2029-08-31', '456', DATE '2025-08-15', 'ACTIVE',  102, 2);
INSERT INTO Card VALUES (3, '5100123400000003', 'CREDIT', DATE '2028-11-30', '789', DATE '2024-11-20', 'ACTIVE',  103, 3);
INSERT INTO Card VALUES (4, '4000123400000004', 'DEBIT',  DATE '2028-11-30', '045', DATE '2024-11-20', 'BLOCKED', 103, 4);
INSERT INTO Card VALUES (5, '4000123400000005', 'DEBIT',  DATE '2026-03-31', '321', DATE '2023-03-01', 'EXPIRED', 105, 5);
INSERT INTO Card VALUES (6, '5100123400000006', 'CREDIT', DATE '2029-02-28', '654', DATE '2025-02-10', 'ACTIVE',  107, 6);
INSERT INTO Card VALUES (7, '4000123400000007', 'DEBIT',  DATE '2030-01-31', '987', DATE '2026-01-05', 'ACTIVE',  108, 7);
INSERT INTO Card VALUES (8, '4000123400000008', 'DEBIT',  DATE '2030-04-30', '012', DATE '2025-04-10', 'ACTIVE',  110, 1);

-- -------------------------------------------------------------
-- Loan  (columns: id, amount, rate %, term months, application date, status, customer)
--   Lina (2) and Rana (4) have no loans; loan 5 PENDING, loan 6 REJECTED
-- -------------------------------------------------------------
INSERT INTO Loan VALUES (1, 50000, 7.50, 60, DATE '2025-01-10', 'APPROVED', 1);
INSERT INTO Loan VALUES (2, 20000, 6.00, 24, DATE '2025-03-01', 'APPROVED', 3);
INSERT INTO Loan VALUES (3, 30000, 8.00, 36, DATE '2025-02-15', 'APPROVED', 5);
INSERT INTO Loan VALUES (4, 10000, 5.50, 12, DATE '2025-06-01', 'APPROVED', 6);
INSERT INTO Loan VALUES (5, 15000, 9.00, 24, DATE '2026-11-20', 'PENDING',  7);
INSERT INTO Loan VALUES (6,  8000, 7.00, 12, DATE '2026-10-05', 'REJECTED', 8);

-- -------------------------------------------------------------
-- Loan_Payment
-- columns: id, loan, customer, account, payment date, amount,
--          remaining, status, late fee, cut-off (due) date
-- LATE  <=> payment date > cut-off date, and then Late_Fee > 0
-- ON_TIME rows use Late_Fee NULL or 0 (both cases exist on purpose)
-- Late summary (Section 2 point 10): loan 3 = 3 late / 200,
--                                    loan 1 = 2 late / 125, loan 2 = 1 late / 25
-- -------------------------------------------------------------
-- Loan 1: Ahmad (1), installment 2000, paid from 101 or 110
INSERT INTO Loan_Payment VALUES (1,  1, 1, 101, DATE '2026-02-08', 2000, 48000, 'ON_TIME', NULL, DATE '2026-02-10');
INSERT INTO Loan_Payment VALUES (2,  1, 1, 101, DATE '2026-03-15', 2000, 46000, 'LATE',      50, DATE '2026-03-10');
INSERT INTO Loan_Payment VALUES (3,  1, 1, 110, DATE '2026-04-09', 2000, 44000, 'ON_TIME',    0, DATE '2026-04-10');
INSERT INTO Loan_Payment VALUES (4,  1, 1, 101, DATE '2026-05-20', 2000, 42000, 'LATE',      75, DATE '2026-05-10');
-- Loan 2: Omar (3), installment 1000, paid from 103 or 104
INSERT INTO Loan_Payment VALUES (5,  2, 3, 104, DATE '2026-01-01', 1000, 19000, 'ON_TIME', NULL, DATE '2026-01-01');
INSERT INTO Loan_Payment VALUES (6,  2, 3, 104, DATE '2026-02-01', 1000, 18000, 'ON_TIME', NULL, DATE '2026-02-01');
INSERT INTO Loan_Payment VALUES (7,  2, 3, 103, DATE '2026-03-05', 1000, 17000, 'LATE',      25, DATE '2026-03-01');
-- Loan 3: Khaled (5), installment 1000, paid from 105 or 106
INSERT INTO Loan_Payment VALUES (8,  3, 5, 106, DATE '2026-01-20', 1000, 29000, 'LATE',      40, DATE '2026-01-15');
INSERT INTO Loan_Payment VALUES (9,  3, 5, 106, DATE '2026-02-25', 1000, 28000, 'LATE',      60, DATE '2026-02-15');
INSERT INTO Loan_Payment VALUES (10, 3, 5, 105, DATE '2026-03-14', 1000, 27000, 'ON_TIME', NULL, DATE '2026-03-15');
INSERT INTO Loan_Payment VALUES (11, 3, 5, 106, DATE '2026-04-30', 1000, 26000, 'LATE',     100, DATE '2026-04-15');
-- Loan 4: Maya (6), installment 2500, paid from 107
INSERT INTO Loan_Payment VALUES (12, 4, 6, 107, DATE '2026-07-01', 2500,  7500, 'ON_TIME', NULL, DATE '2026-07-01');
INSERT INTO Loan_Payment VALUES (13, 4, 6, 107, DATE '2026-08-01', 2500,  5000, 'ON_TIME',    0, DATE '2026-08-01');

-- -------------------------------------------------------------
-- Transactions
-- columns: id, date, type, amount, description,
--          sender, receiver, external customer, card, employee
-- every account 101..110 appears at least once (ERD: mandatory)
-- employee NULL = ATM / online;  card NULL = no card used
-- -------------------------------------------------------------
-- opening / cash deposits at the counter
INSERT INTO Transactions VALUES (1,  TO_DATE('2026-01-05 09:15','YYYY-MM-DD HH24:MI'), 'DEPOSIT',     5000, 'Cash deposit',            101, NULL, NULL, NULL, 2);
INSERT INTO Transactions VALUES (2,  TO_DATE('2026-01-06 10:02','YYYY-MM-DD HH24:MI'), 'DEPOSIT',     3000, 'Cash deposit',            102, NULL, NULL, NULL, 2);
INSERT INTO Transactions VALUES (3,  TO_DATE('2026-01-07 11:40','YYYY-MM-DD HH24:MI'), 'DEPOSIT',    20000, 'Savings deposit',         103, NULL, NULL, NULL, 3);
INSERT INTO Transactions VALUES (4,  TO_DATE('2026-01-08 19:30','YYYY-MM-DD HH24:MI'), 'DEPOSIT',     8000, 'ATM cash deposit',        104, NULL, NULL, NULL, NULL);
INSERT INTO Transactions VALUES (5,  TO_DATE('2026-01-10 09:05','YYYY-MM-DD HH24:MI'), 'DEPOSIT',    12000, 'Cash deposit',            105, NULL, NULL, NULL, 3);
INSERT INTO Transactions VALUES (6,  TO_DATE('2026-01-12 12:20','YYYY-MM-DD HH24:MI'), 'DEPOSIT',    15000, 'Salary deposit',          106, NULL, NULL, NULL, 2);
INSERT INTO Transactions VALUES (7,  TO_DATE('2026-01-14 10:45','YYYY-MM-DD HH24:MI'), 'DEPOSIT',     9000, 'Cash deposit',            107, NULL, NULL, NULL, 6);
INSERT INTO Transactions VALUES (8,  TO_DATE('2026-01-15 13:00','YYYY-MM-DD HH24:MI'), 'DEPOSIT',   150000, 'Property sale deposit',   108, NULL, NULL, NULL, 5);
INSERT INTO Transactions VALUES (9,  TO_DATE('2026-10-01 09:30','YYYY-MM-DD HH24:MI'), 'DEPOSIT',      500, 'Opening deposit',         109, NULL, NULL, NULL, 6);
INSERT INTO Transactions VALUES (10, TO_DATE('2026-01-20 11:10','YYYY-MM-DD HH24:MI'), 'DEPOSIT',     7000, 'Cash deposit',            110, NULL, NULL, NULL, 6);
-- card withdrawals (card belongs to the sender account)
INSERT INTO Transactions VALUES (11, TO_DATE('2026-02-03 20:15','YYYY-MM-DD HH24:MI'), 'WITHDRAWAL',   200, 'ATM withdrawal',          101, NULL, NULL,    1, NULL);
INSERT INTO Transactions VALUES (12, TO_DATE('2026-02-04 18:40','YYYY-MM-DD HH24:MI'), 'WITHDRAWAL',  1000, 'ATM withdrawal',          103, NULL, NULL,    3, NULL);
INSERT INTO Transactions VALUES (13, TO_DATE('2026-03-11 17:25','YYYY-MM-DD HH24:MI'), 'WITHDRAWAL',   400, 'ATM withdrawal',          107, NULL, NULL,    6, NULL);
-- internal transfers
INSERT INTO Transactions VALUES (14, TO_DATE('2026-02-10 08:50','YYYY-MM-DD HH24:MI'), 'TRANSFER',     500, 'Online transfer',         101,  102, NULL, NULL, NULL);
INSERT INTO Transactions VALUES (15, TO_DATE('2026-02-11 09:10','YYYY-MM-DD HH24:MI'), 'TRANSFER',     300, 'Online transfer',         102,  101, NULL, NULL, NULL);
INSERT INTO Transactions VALUES (16, TO_DATE('2026-03-01 10:00','YYYY-MM-DD HH24:MI'), 'TRANSFER',    2500, 'Transfer at branch',      108,  110, NULL, NULL, 5);
INSERT INTO Transactions VALUES (17, TO_DATE('2026-04-02 14:35','YYYY-MM-DD HH24:MI'), 'TRANSFER',     750, 'Online transfer',         106,  104, NULL, NULL, NULL);
-- transfers to external customers
INSERT INTO Transactions VALUES (18, TO_DATE('2026-03-05 11:20','YYYY-MM-DD HH24:MI'), 'TRANSFER',    1200, 'Transfer to other bank',  105, NULL,    1, NULL, 6);
INSERT INTO Transactions VALUES (19, TO_DATE('2026-05-18 12:05','YYYY-MM-DD HH24:MI'), 'TRANSFER',    3000, 'Transfer to other bank',  108, NULL,    2, NULL, 7);
-- a large deposit (> 10,000)
INSERT INTO Transactions VALUES (20, TO_DATE('2026-06-01 09:45','YYYY-MM-DD HH24:MI'), 'DEPOSIT',    11000, 'Bonus deposit',           104, NULL, NULL, NULL, 3);

-- A fresh load must include all 13 payments before the bulk history is added.
DECLARE
    v_count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_count FROM Loan_Payment;
    IF v_count <> 13 THEN
        RAISE_APPLICATION_ERROR(-20114, 'Base seed must contain exactly 13 loan payments.');
    END IF;
END;
/
COMMIT;
SET DEFINE ON
SET FEEDBACK ON

-- =============================================================
-- Verification (outputs for the report)
-- Every "rule check" below must return 0.
-- =============================================================
SET PAGESIZE 100
SET LINESIZE 200
COLUMN table_name FORMAT A20
COLUMN rule_check FORMAT A55

PROMPT ===== Row count per table =====
SELECT 'BRANCH' AS table_name, COUNT(*) AS row_count FROM Branch
UNION ALL SELECT 'CUSTOMER',          COUNT(*) FROM Customer
UNION ALL SELECT 'EXTERNAL_CUSTOMER', COUNT(*) FROM External_Customer
UNION ALL SELECT 'EMPLOYEE',          COUNT(*) FROM Employee
UNION ALL SELECT 'ACCOUNT',           COUNT(*) FROM Account
UNION ALL SELECT 'CUSTOMER_ACCOUNT',  COUNT(*) FROM Customer_Account
UNION ALL SELECT 'CARD',              COUNT(*) FROM Card
UNION ALL SELECT 'LOAN',              COUNT(*) FROM Loan
UNION ALL SELECT 'LOAN_PAYMENT',      COUNT(*) FROM Loan_Payment
UNION ALL SELECT 'TRANSACTIONS',      COUNT(*) FROM Transactions;

PROMPT ===== Business rules (all must be 0) =====
SELECT 'Accounts without an owner' AS rule_check, COUNT(*) AS violations
FROM Account a
WHERE NOT EXISTS (SELECT 1 FROM Customer_Account ca WHERE ca.Account_ID = a.Account_ID)
UNION ALL
SELECT 'Customers without an account', COUNT(*)
FROM Customer c
WHERE NOT EXISTS (SELECT 1 FROM Customer_Account ca WHERE ca.Customer_ID = c.Customer_ID)
UNION ALL
SELECT 'Accounts whose shares do not add up to 100', COUNT(*)
FROM (SELECT Account_ID FROM Customer_Account
      GROUP BY Account_ID HAVING SUM(Ownership_Share) <> 100)
UNION ALL
SELECT 'Accounts without any transaction', COUNT(*)
FROM Account a
WHERE NOT EXISTS (SELECT 1 FROM Transactions t
                  WHERE a.Account_ID IN (t.Sender_Account_ID, t.Receiver_Account_ID))
UNION ALL
SELECT 'Payments by a customer other than the borrower', COUNT(*)
FROM Loan_Payment lp JOIN Loan l ON l.Loan_ID = lp.Loan_ID
WHERE lp.Customer_ID <> l.Customer_ID
UNION ALL
SELECT 'Payments on loans that are not APPROVED', COUNT(*)
FROM Loan_Payment lp JOIN Loan l ON l.Loan_ID = lp.Loan_ID
WHERE l.Approval_Status <> 'APPROVED'
UNION ALL
SELECT 'Wrong Remaining_Balance', COUNT(*)
FROM (SELECT lp.Remaining_Balance,
             l.Loan_Amount - SUM(lp.Payment_Amount)
                 OVER (PARTITION BY lp.Loan_ID
                       ORDER BY lp.Payment_Date, lp.Payment_ID) AS expected
      FROM Loan_Payment lp JOIN Loan l ON l.Loan_ID = lp.Loan_ID)
WHERE Remaining_Balance <> expected
UNION ALL
SELECT 'Payment status not matching dates / late fee', COUNT(*)
FROM Loan_Payment
WHERE (Payment_Status = 'LATE'    AND (Payment_Date <= Account_Cut_Off_Date OR NVL(Late_Fee, 0) = 0))
   OR (Payment_Status = 'ON_TIME' AND (Payment_Date >  Account_Cut_Off_Date OR NVL(Late_Fee, 0) > 0))
UNION ALL
SELECT 'Expired cards not marked EXPIRED', COUNT(*)
FROM Card
WHERE Expiration_Date < TRUNC(SYSDATE) AND Card_Status <> 'EXPIRED'
UNION ALL
SELECT 'Card used on an account it does not belong to', COUNT(*)
FROM Transactions t JOIN Card c ON c.Card_ID = t.Card_ID
WHERE c.Account_ID <> t.Sender_Account_ID;

SPOOL OFF
PROMPT Seed loaded. Output saved in seed_output.log
