-- =============================================================
-- 10_schema.sql  -  Section 1, point 10: build the bank schema
-- Run as HOMEWORKU (NOT as sysdba):
--     sqlplus homeworku/homework123
--     SQL> @10_schema.sql
-- Design reference: design/schema_design.md
-- To start over: @10_drop.sql then run this file again.
-- =============================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 200
SPOOL schema_output.log CREATE

SHOW USER

-- -------------------------------------------------------------
-- Level 1: tables that depend on nothing
-- -------------------------------------------------------------
CREATE TABLE Branch (
    Branch_ID     NUMBER(10)     CONSTRAINT pk_branch PRIMARY KEY,
    Branch_Code   VARCHAR2(10)   NOT NULL,
    Address       VARCHAR2(200)  NOT NULL,
    Phone         VARCHAR2(20),
    CONSTRAINT uq_branch_code UNIQUE (Branch_Code)
);

CREATE TABLE Customer (
    Customer_ID    NUMBER(10)     CONSTRAINT pk_customer PRIMARY KEY,
    First_Name     VARCHAR2(50)   NOT NULL,
    Last_Name      VARCHAR2(50)   NOT NULL,
    Date_of_Birth  DATE           NOT NULL,
    Address        VARCHAR2(200),
    Phone          VARCHAR2(20),
    Email          VARCHAR2(100),
    CONSTRAINT uq_customer_email UNIQUE (Email)
);

CREATE TABLE External_Customer (
    ECustomer_ID    NUMBER(10)     CONSTRAINT pk_external_customer PRIMARY KEY,
    First_Name      VARCHAR2(50)   NOT NULL,
    Last_Name       VARCHAR2(50)   NOT NULL,
    Bank_Name       VARCHAR2(100)  NOT NULL,
    IBAN_Number     VARCHAR2(34)   NOT NULL,
    Account_Number  VARCHAR2(30),
    CONSTRAINT uq_ext_customer_iban UNIQUE (IBAN_Number)
);

-- -------------------------------------------------------------
-- Level 2
-- -------------------------------------------------------------
CREATE TABLE Employee (
    Employee_ID  NUMBER(10)    CONSTRAINT pk_employee PRIMARY KEY,
    First_Name   VARCHAR2(50)  NOT NULL,
    Last_Name    VARCHAR2(50)  NOT NULL,
    Position     VARCHAR2(20)  NOT NULL,
    Branch_ID    NUMBER(10)    NOT NULL,
    CONSTRAINT chk_employee_position
        CHECK (Position IN ('MANAGER', 'TELLER', 'LOAN_OFFICER', 'CLERK')),
    CONSTRAINT fk_employee_branch
        FOREIGN KEY (Branch_ID) REFERENCES Branch (Branch_ID)
);

CREATE TABLE Account (
    Account_ID      NUMBER(10)     CONSTRAINT pk_account PRIMARY KEY,
    Account_Number  VARCHAR2(20)   NOT NULL,
    Account_Type    VARCHAR2(10)   NOT NULL,
    Balance         NUMBER(15,2)   DEFAULT 0 NOT NULL,
    Opening_Date    DATE           DEFAULT SYSDATE NOT NULL,
    Branch_ID       NUMBER(10)     NOT NULL,
    CONSTRAINT uq_account_number  UNIQUE (Account_Number),
    CONSTRAINT chk_account_type   CHECK (Account_Type IN ('SAVINGS', 'CURRENT')),
    CONSTRAINT chk_account_balance CHECK (Balance >= 0),
    CONSTRAINT fk_account_branch
        FOREIGN KEY (Branch_ID) REFERENCES Branch (Branch_ID)
);

CREATE TABLE Loan (
    Loan_ID           NUMBER(10)    CONSTRAINT pk_loan PRIMARY KEY,
    Loan_Amount       NUMBER(15,2)  NOT NULL,
    Interest_Rate     NUMBER(5,2)   NOT NULL,
    Term              NUMBER(3)     NOT NULL,
    Application_Date  DATE          DEFAULT SYSDATE NOT NULL,
    Approval_Status   VARCHAR2(10)  DEFAULT 'PENDING' NOT NULL,
    Customer_ID       NUMBER(10)    NOT NULL,
    CONSTRAINT chk_loan_amount CHECK (Loan_Amount > 0),
    CONSTRAINT chk_loan_rate   CHECK (Interest_Rate >= 0),
    CONSTRAINT chk_loan_term   CHECK (Term > 0),
    CONSTRAINT chk_loan_status
        CHECK (Approval_Status IN ('PENDING', 'APPROVED', 'REJECTED')),
    CONSTRAINT fk_loan_customer
        FOREIGN KEY (Customer_ID) REFERENCES Customer (Customer_ID)
);

-- -------------------------------------------------------------
-- Level 3: M:N bridge between Customer and Account
-- -------------------------------------------------------------
CREATE TABLE Customer_Account (
    Customer_ID      NUMBER(10)   NOT NULL,
    Account_ID       NUMBER(10)   NOT NULL,
    Ownership_Share  NUMBER(5,2)  NOT NULL,
    CONSTRAINT pk_customer_account PRIMARY KEY (Customer_ID, Account_ID),
    CONSTRAINT chk_cust_acc_share
        CHECK (Ownership_Share > 0 AND Ownership_Share <= 100),
    CONSTRAINT fk_cust_acc_customer
        FOREIGN KEY (Customer_ID) REFERENCES Customer (Customer_ID),
    CONSTRAINT fk_cust_acc_account
        FOREIGN KEY (Account_ID) REFERENCES Account (Account_ID)
);

-- -------------------------------------------------------------
-- Level 4
-- -------------------------------------------------------------
CREATE TABLE Card (
    Card_ID          NUMBER(10)    CONSTRAINT pk_card PRIMARY KEY,
    Card_Number      VARCHAR2(16)  NOT NULL,
    Card_Type        VARCHAR2(10)  NOT NULL,
    Expiration_Date  DATE          NOT NULL,
    CVV_Code         VARCHAR2(3)   NOT NULL,
    Issue_Date       DATE          NOT NULL,
    Card_Status      VARCHAR2(10)  NOT NULL,
    Account_ID       NUMBER(10)    NOT NULL,
    Customer_ID      NUMBER(10)    NOT NULL,
    CONSTRAINT uq_card_number  UNIQUE (Card_Number),
    CONSTRAINT chk_card_type   CHECK (Card_Type IN ('DEBIT', 'CREDIT')),
    CONSTRAINT chk_card_status CHECK (Card_Status IN ('ACTIVE', 'BLOCKED', 'EXPIRED')),
    CONSTRAINT chk_card_dates  CHECK (Expiration_Date > Issue_Date),
    CONSTRAINT fk_card_account
        FOREIGN KEY (Account_ID) REFERENCES Account (Account_ID),
    CONSTRAINT fk_card_customer
        FOREIGN KEY (Customer_ID) REFERENCES Customer (Customer_ID),
    -- the card holder must be one of the owners of the card's account
    CONSTRAINT fk_card_cust_acc
        FOREIGN KEY (Customer_ID, Account_ID)
        REFERENCES Customer_Account (Customer_ID, Account_ID)
);

CREATE TABLE Loan_Payment (
    Payment_ID            NUMBER(10)    CONSTRAINT pk_loan_payment PRIMARY KEY,
    Loan_ID               NUMBER(10)    NOT NULL,
    Customer_ID           NUMBER(10)    NOT NULL,
    Account_ID            NUMBER(10)    NOT NULL,
    Payment_Date          DATE          DEFAULT SYSDATE NOT NULL,
    Payment_Amount        NUMBER(15,2)  NOT NULL,
    Remaining_Balance     NUMBER(15,2)  NOT NULL,
    Payment_Status        VARCHAR2(10)  NOT NULL,
    Late_Fee              NUMBER(10,2),
    Account_Cut_Off_Date  DATE          NOT NULL,
    CONSTRAINT chk_lp_amount    CHECK (Payment_Amount > 0),
    CONSTRAINT chk_lp_remaining CHECK (Remaining_Balance >= 0),
    CONSTRAINT chk_lp_status    CHECK (Payment_Status IN ('ON_TIME', 'LATE')),
    CONSTRAINT chk_lp_late_fee  CHECK (Late_Fee >= 0),
    CONSTRAINT fk_lp_loan
        FOREIGN KEY (Loan_ID) REFERENCES Loan (Loan_ID),
    CONSTRAINT fk_lp_customer
        FOREIGN KEY (Customer_ID) REFERENCES Customer (Customer_ID),
    CONSTRAINT fk_lp_account
        FOREIGN KEY (Account_ID) REFERENCES Account (Account_ID),
    -- the payment must come from an account owned by the paying customer
    CONSTRAINT fk_lp_cust_acc
        FOREIGN KEY (Customer_ID, Account_ID)
        REFERENCES Customer_Account (Customer_ID, Account_ID)
);

-- -------------------------------------------------------------
-- Level 5
-- -------------------------------------------------------------
CREATE TABLE Transactions (
    Transaction_ID       NUMBER(10)     CONSTRAINT pk_transactions PRIMARY KEY,
    Transaction_Date     DATE           DEFAULT SYSDATE NOT NULL,
    Transaction_Type     VARCHAR2(10)   NOT NULL,
    Amount               NUMBER(15,2)   NOT NULL,
    Description          VARCHAR2(200),
    Sender_Account_ID    NUMBER(10)     NOT NULL,
    Receiver_Account_ID  NUMBER(10),
    ECustomer_ID         NUMBER(10),
    Card_ID              NUMBER(10),
    Employee_ID          NUMBER(10),
    CONSTRAINT chk_trx_type
        CHECK (Transaction_Type IN ('WITHDRAWAL', 'TRANSFER', 'DEPOSIT')),
    CONSTRAINT chk_trx_amount CHECK (Amount > 0),
    -- DEPOSIT / WITHDRAWAL: no counter-party
    -- TRANSFER: exactly one of (internal receiver, external customer)
    CONSTRAINT chk_trx_parties CHECK (
        (Transaction_Type IN ('DEPOSIT', 'WITHDRAWAL')
            AND Receiver_Account_ID IS NULL AND ECustomer_ID IS NULL)
        OR
        (Transaction_Type = 'TRANSFER'
            AND (   (Receiver_Account_ID IS NOT NULL AND ECustomer_ID IS NULL)
                 OR (Receiver_Account_ID IS NULL AND ECustomer_ID IS NOT NULL)))
    ),
    CONSTRAINT chk_trx_diff_acc CHECK (Receiver_Account_ID <> Sender_Account_ID),
    CONSTRAINT fk_trx_sender
        FOREIGN KEY (Sender_Account_ID) REFERENCES Account (Account_ID),
    CONSTRAINT fk_trx_receiver
        FOREIGN KEY (Receiver_Account_ID) REFERENCES Account (Account_ID),
    CONSTRAINT fk_trx_ecustomer
        FOREIGN KEY (ECustomer_ID) REFERENCES External_Customer (ECustomer_ID),
    CONSTRAINT fk_trx_card
        FOREIGN KEY (Card_ID) REFERENCES Card (Card_ID),
    CONSTRAINT fk_trx_employee
        FOREIGN KEY (Employee_ID) REFERENCES Employee (Employee_ID)
);

-- =============================================================
-- Verification (outputs for the report)
-- =============================================================
COLUMN table_name      FORMAT A20
COLUMN tablespace_name FORMAT A15
COLUMN constraint_name FORMAT A25
COLUMN parent_table    FORMAT A20
COLUMN index_name      FORMAT A25

PROMPT ===== Tables and their tablespace (all must be HOMEWORKTS) =====
SELECT table_name, tablespace_name
FROM user_tables
ORDER BY table_name;

PROMPT ===== Named constraints per table (P=PK, U=UNIQUE, R=FK, C=CHECK) =====
SELECT table_name, constraint_type, constraint_name
FROM user_constraints
WHERE constraint_name NOT LIKE 'SYS\_%' ESCAPE '\'
ORDER BY table_name, constraint_type, constraint_name;

PROMPT ===== Foreign keys: child -> parent =====
SELECT c.table_name      AS table_name,
       c.constraint_name AS constraint_name,
       p.table_name      AS parent_table
FROM user_constraints c
JOIN user_constraints p ON c.r_constraint_name = p.constraint_name
WHERE c.constraint_type = 'R'
ORDER BY c.table_name, c.constraint_name;

PROMPT ===== Indexes (only the automatic PK / UNIQUE ones should exist) =====
SELECT table_name, index_name, uniqueness
FROM user_indexes
ORDER BY table_name, index_name;

SPOOL OFF
SET ECHO OFF
PROMPT Schema created. Output saved in schema_output.log
