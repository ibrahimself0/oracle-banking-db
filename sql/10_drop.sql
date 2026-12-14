-- =============================================================
-- 10_drop.sql  -  drop all bank tables (reverse creation order)
-- Run as HOMEWORKU:   SQL> @10_drop.sql
-- PURGE skips the recycle bin (dropped tables would still use quota).
-- "table does not exist" errors are harmless.
-- =============================================================
WHENEVER SQLERROR CONTINUE
SET ECHO ON

DROP TABLE Transactions      CASCADE CONSTRAINTS PURGE;
DROP TABLE Loan_Payment      CASCADE CONSTRAINTS PURGE;
DROP TABLE Card              CASCADE CONSTRAINTS PURGE;
DROP TABLE Customer_Account  CASCADE CONSTRAINTS PURGE;
DROP TABLE Loan              CASCADE CONSTRAINTS PURGE;
DROP TABLE Account           CASCADE CONSTRAINTS PURGE;
DROP TABLE Employee          CASCADE CONSTRAINTS PURGE;
DROP TABLE External_Customer CASCADE CONSTRAINTS PURGE;
DROP TABLE Customer          CASCADE CONSTRAINTS PURGE;
DROP TABLE Branch            CASCADE CONSTRAINTS PURGE;

SET ECHO OFF
SELECT COUNT(*) AS tables_left FROM user_tables;
