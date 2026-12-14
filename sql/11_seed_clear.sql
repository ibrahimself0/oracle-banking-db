-- =============================================================
-- 11_seed_clear.sql  -  delete ALL rows from the bank tables
-- (tables stay, only the data goes). Run as HOMEWORKU.
-- Order = children first, parents last.
-- =============================================================
SET ECHO ON
DELETE FROM Transactions;
DELETE FROM Loan_Payment;
DELETE FROM Card;
DELETE FROM Customer_Account;
DELETE FROM Loan;
DELETE FROM Account;
DELETE FROM Employee;
DELETE FROM External_Customer;
DELETE FROM Customer;
DELETE FROM Branch;
COMMIT;
SET ECHO OFF
