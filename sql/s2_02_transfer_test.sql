-- Manual only, on a dedicated test database. The successful call commits.
-- Run after the deadlock demonstration, or on another copy of the seed.
SET SERVEROUTPUT ON
SET LINESIZE 200
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
    v_count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_count FROM Account
    WHERE (Account_ID = 101 AND Balance = 12500)
       OR (Account_ID = 102 AND Balance = 4800);
    IF v_count <> 2 THEN
        RAISE_APPLICATION_ERROR(-20112, 'Transfer test requires the original balances of 101 and 102.');
    END IF;
    SELECT COUNT(*) INTO v_count FROM Transactions WHERE Transaction_ID >= 101000;
    IF v_count <> 0 THEN
        RAISE_APPLICATION_ERROR(-20113, 'Transfer test requires a fresh test copy.');
    END IF;
END;
/
SELECT Account_ID, Balance FROM Account WHERE Account_ID IN (101, 102) ORDER BY 1;
EXEC sp_transfer(101, 102, 100)
SELECT Account_ID, Balance FROM Account WHERE Account_ID IN (101, 102) ORDER BY 1;

WHENEVER SQLERROR CONTINUE NONE
-- Expected errors: ORA-20010, 20012, 20015, 20013, 20014.
EXEC sp_transfer(101, 102, -5)
EXEC sp_transfer(101, 101, 10)
EXEC sp_transfer(101, 102, 999999)
EXEC sp_transfer(999, 102, 10)
EXEC sp_transfer(101, 999, 10)

SELECT Transaction_ID, Amount, Sender_Account_ID, Receiver_Account_ID
FROM Transactions WHERE Transaction_ID >= 101000 ORDER BY 1;
