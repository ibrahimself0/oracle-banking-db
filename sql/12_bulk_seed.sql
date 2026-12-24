-- =============================================================
-- 12_bulk_seed.sql - Large, deterministic data set for S2 points 9 and 10
-- Run as HOMEWORKU after 10_schema.sql and 11_seed.sql:
--     sqlplus homeworku/homework123
--     SQL> @12_bulk_seed.sql
--
-- Adds:
--   1,000 customers, accounts, ownership rows, cards and transactions
--   2,000 approved loans (two per new customer)
--   80,000 loan payments (40 per loan, every fourth payment is late)
--
-- Reserved ID ranges:
--   Customer / Account / Card / Transactions : 100,000 .. 100,999
--   Loan                                      : 100,000 .. 101,999
--   Loan_Payment                              : 100,000 .. 179,999
-- The lower range starting at 1,000 stays free for future team sequences.
-- =============================================================
SET SERVEROUTPUT ON SIZE UNLIMITED
SET ECHO OFF
SET FEEDBACK ON
SET TIMING ON
SET LINESIZE 200
SET PAGESIZE 100
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL bulk_seed_output.log

SHOW USER

DECLARE
    c_customer_count       CONSTANT PLS_INTEGER := 1000;
    c_loans_per_customer   CONSTANT PLS_INTEGER := 2;
    c_payments_per_loan    CONSTANT PLS_INTEGER := 40;
    c_min_remaining_mb     CONSTANT NUMBER      := 60;

    v_existing_rows       NUMBER;
    v_remaining_mb        NUMBER;
BEGIN
    -- The quota is shared by tables and indexes. Keep at least 60 MB free
    -- before loading so there is room for the data and the later indexes.
    SELECT (max_bytes - bytes) / 1024 / 1024
    INTO v_remaining_mb
    FROM user_ts_quotas
    WHERE tablespace_name = 'HOMEWORKTS';

    DBMS_OUTPUT.PUT_LINE(
        'Quota remaining before load: ' ||
        TO_CHAR(v_remaining_mb, 'FM999990.000') || ' MB'
    );

    IF v_remaining_mb < c_min_remaining_mb THEN
        RAISE_APPLICATION_ERROR(
            -20001,
            'Bulk seed stopped: at least ' || c_min_remaining_mb ||
            ' MB of quota must be free.'
        );
    END IF;

    -- Refuse to run if any reserved range is already in use. This prevents
    -- duplicate data and avoids conflicts with future team sequences.
    SELECT SUM(row_count)
    INTO v_existing_rows
    FROM (
        SELECT COUNT(*) row_count FROM Customer
        WHERE Customer_ID BETWEEN 100000 AND 100999
        UNION ALL
        SELECT COUNT(*) FROM Account
        WHERE Account_ID BETWEEN 100000 AND 100999
        UNION ALL
        SELECT COUNT(*) FROM Card
        WHERE Card_ID BETWEEN 100000 AND 100999
        UNION ALL
        SELECT COUNT(*) FROM Transactions
        WHERE Transaction_ID BETWEEN 100000 AND 100999
        UNION ALL
        SELECT COUNT(*) FROM Loan
        WHERE Loan_ID BETWEEN 100000 AND 101999
        UNION ALL
        SELECT COUNT(*) FROM Loan_Payment
        WHERE Payment_ID BETWEEN 100000 AND 179999
    );

    IF v_existing_rows > 0 THEN
        RAISE_APPLICATION_ERROR(
            -20002,
            'Bulk seed stopped: a reserved ID range is already in use.'
        );
    END IF;

    -- One customer per generated number: Customer_ID 100000..100999.
    INSERT INTO Customer (
        Customer_ID, First_Name, Last_Name, Date_of_Birth,
        Address, Phone, Email
    )
    SELECT 99999 + LEVEL,
           'BulkFirst' || TO_CHAR(99999 + LEVEL),
           'BulkLast'  || TO_CHAR(99999 + LEVEL),
           ADD_MONTHS(DATE '1975-01-01', MOD(LEVEL - 1, 360)),
           'Bulk Address ' || TO_CHAR(99999 + LEVEL),
           '09' || LPAD(TO_CHAR(99999 + LEVEL), 8, '0'),
           'bulk' || TO_CHAR(99999 + LEVEL) || '@bank.test'
    FROM dual
    CONNECT BY LEVEL <= c_customer_count;
    DBMS_OUTPUT.PUT_LINE('Customers inserted: ' || SQL%ROWCOUNT);

    -- Account_ID equals its owner Customer_ID to keep relationships clear.
    INSERT INTO Account (
        Account_ID, Account_Number, Account_Type, Balance,
        Opening_Date, Branch_ID
    )
    SELECT 99999 + LEVEL,
           'BULK-' || LPAD(TO_CHAR(99999 + LEVEL), 10, '0'),
           CASE WHEN MOD(LEVEL, 2) = 0 THEN 'SAVINGS' ELSE 'CURRENT' END,
           10000 + MOD(LEVEL, 100) * 100,
           DATE '2022-01-01' + MOD(LEVEL - 1, 365),
           1 + MOD(LEVEL - 1, 2)
    FROM dual
    CONNECT BY LEVEL <= c_customer_count;
    DBMS_OUTPUT.PUT_LINE('Accounts inserted: ' || SQL%ROWCOUNT);

    INSERT INTO Customer_Account (
        Customer_ID, Account_ID, Ownership_Share
    )
    SELECT 99999 + LEVEL, 99999 + LEVEL, 100
    FROM dual
    CONNECT BY LEVEL <= c_customer_count;
    DBMS_OUTPUT.PUT_LINE('Ownership rows inserted: ' || SQL%ROWCOUNT);

    INSERT INTO Card (
        Card_ID, Card_Number, Card_Type, Expiration_Date, CVV_Code,
        Issue_Date, Card_Status, Account_ID, Customer_ID
    )
    SELECT 99999 + LEVEL,
           '6' || LPAD(TO_CHAR(99999 + LEVEL), 15, '0'),
           CASE WHEN MOD(LEVEL, 2) = 0 THEN 'DEBIT' ELSE 'CREDIT' END,
           DATE '2030-12-31',
           LPAD(TO_CHAR(MOD(99999 + LEVEL, 1000)), 3, '0'),
           DATE '2026-01-01',
           'ACTIVE',
           99999 + LEVEL,
           99999 + LEVEL
    FROM dual
    CONNECT BY LEVEL <= c_customer_count;
    DBMS_OUTPUT.PUT_LINE('Cards inserted: ' || SQL%ROWCOUNT);

    -- Two approved loans per generated customer.
    INSERT INTO Loan (
        Loan_ID, Loan_Amount, Interest_Rate, Term,
        Application_Date, Approval_Status, Customer_ID
    )
    SELECT 99999 + LEVEL,
           50000 + MOD(LEVEL - 1, 10) * 1000,
           5 + MOD(LEVEL - 1, 6) * 0.5,
           60,
           DATE '2022-12-01',
           'APPROVED',
           100000 + MOD(LEVEL - 1, c_customer_count)
    FROM dual
    CONNECT BY LEVEL <= c_customer_count * c_loans_per_customer;
    DBMS_OUTPUT.PUT_LINE('Loans inserted: ' || SQL%ROWCOUNT);

    -- Forty payments per loan. Every fourth payment is five days late;
    -- all other payments are two days early.
    INSERT INTO Loan_Payment (
        Payment_ID, Loan_ID, Customer_ID, Account_ID,
        Payment_Date, Payment_Amount, Remaining_Balance,
        Payment_Status, Late_Fee, Account_Cut_Off_Date
    )
    SELECT payment_id,
           loan_id,
           customer_id,
           customer_id AS account_id,
           due_date + CASE WHEN MOD(installment_no, 4) = 0 THEN 5 ELSE -2 END,
           1000,
           loan_amount - installment_no * 1000,
           CASE WHEN MOD(installment_no, 4) = 0 THEN 'LATE' ELSE 'ON_TIME' END,
           CASE WHEN MOD(installment_no, 4) = 0
                THEN 25 + MOD(loan_offset + installment_no, 76)
                ELSE 0
           END,
           due_date
    FROM (
        SELECT payment_id,
               loan_id,
               loan_offset,
               installment_no,
               100000 + MOD(loan_offset, c_customer_count) AS customer_id,
               50000 + MOD(loan_offset, 10) * 1000 AS loan_amount,
               ADD_MONTHS(DATE '2023-01-15', installment_no - 1) AS due_date
        FROM (
            SELECT 99999 + LEVEL AS payment_id,
                   100000 + TRUNC((LEVEL - 1) / c_payments_per_loan) AS loan_id,
                   TRUNC((LEVEL - 1) / c_payments_per_loan) AS loan_offset,
                   MOD(LEVEL - 1, c_payments_per_loan) + 1 AS installment_no
            FROM dual
            CONNECT BY LEVEL <= c_customer_count
                                * c_loans_per_customer
                                * c_payments_per_loan
        )
    );
    DBMS_OUTPUT.PUT_LINE('Loan payments inserted: ' || SQL%ROWCOUNT);

    -- One deposit per new account satisfies the mandatory transaction rule.
    INSERT INTO Transactions (
        Transaction_ID, Transaction_Date, Transaction_Type, Amount,
        Description, Sender_Account_ID, Receiver_Account_ID,
        ECustomer_ID, Card_ID, Employee_ID
    )
    SELECT 99999 + LEVEL,
           DATE '2026-01-01' + MOD(LEVEL - 1, 300),
           'DEPOSIT',
           1000 + MOD(LEVEL - 1, 20) * 100,
           'Bulk seed deposit',
           99999 + LEVEL,
           NULL, NULL, NULL, NULL
    FROM dual
    CONNECT BY LEVEL <= c_customer_count;
    DBMS_OUTPUT.PUT_LINE('Transactions inserted: ' || SQL%ROWCOUNT);

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Bulk seed committed successfully.');
END;
/

PROMPT ===== Gather optimizer statistics before baseline plans =====
BEGIN
    DBMS_STATS.GATHER_SCHEMA_STATS(
        ownname          => USER,
        estimate_percent => DBMS_STATS.AUTO_SAMPLE_SIZE,
        method_opt       => 'FOR ALL COLUMNS SIZE 1',
        cascade          => TRUE
    );
END;
/

PROMPT ===== Bulk row counts =====
SELECT 'CUSTOMER' table_name, COUNT(*) bulk_rows
FROM Customer WHERE Customer_ID BETWEEN 100000 AND 100999
UNION ALL
SELECT 'ACCOUNT', COUNT(*) FROM Account WHERE Account_ID BETWEEN 100000 AND 100999
UNION ALL
SELECT 'CUSTOMER_ACCOUNT', COUNT(*) FROM Customer_Account
WHERE Customer_ID BETWEEN 100000 AND 100999
UNION ALL
SELECT 'CARD', COUNT(*) FROM Card WHERE Card_ID BETWEEN 100000 AND 100999
UNION ALL
SELECT 'LOAN', COUNT(*) FROM Loan WHERE Loan_ID BETWEEN 100000 AND 101999
UNION ALL
SELECT 'LOAN_PAYMENT', COUNT(*) FROM Loan_Payment
WHERE Payment_ID BETWEEN 100000 AND 179999
UNION ALL
SELECT 'TRANSACTIONS', COUNT(*) FROM Transactions
WHERE Transaction_ID BETWEEN 100000 AND 100999;

PROMPT ===== Late-payment distribution =====
SELECT Payment_Status, COUNT(*) payment_count,
       ROUND(SUM(NVL(Late_Fee, 0)), 2) total_late_fees
FROM Loan_Payment
WHERE Payment_ID BETWEEN 100000 AND 179999
GROUP BY Payment_Status
ORDER BY Payment_Status;

PROMPT ===== Quota after bulk load =====
SELECT tablespace_name,
       ROUND(bytes/1024/1024, 3) used_mb,
       ROUND(max_bytes/1024/1024, 3) quota_mb,
       ROUND((max_bytes-bytes)/1024/1024, 3) remaining_mb
FROM user_ts_quotas;

PROMPT ===== Optimizer statistics status =====
SELECT table_name, num_rows, blocks,
       TO_CHAR(last_analyzed, 'YYYY-MM-DD HH24:MI') last_analyzed
FROM user_tables
ORDER BY table_name;

SPOOL OFF
SET TIMING OFF
WHENEVER SQLERROR CONTINUE
PROMPT Bulk seed completed. Output saved in bulk_seed_output.log
