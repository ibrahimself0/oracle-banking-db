-- Section 2, point 1: customer net balance
SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100
SPOOL s2_01_output.log CREATE

CREATE OR REPLACE FUNCTION fn_customer_net_balance (
    p_customer_id IN Customer.Customer_ID%TYPE
) RETURN NUMBER
IS
    v_exists NUMBER;
    v_assets NUMBER;
    v_debts  NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_exists 
    FROM Customer 
    WHERE Customer_ID = p_customer_id;
    
    IF v_exists = 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Customer not found: ' || p_customer_id);
    END IF;

    SELECT NVL(SUM(a.Balance * ca.Ownership_Share / 100), 0) INTO v_assets
    FROM Customer_Account ca JOIN Account a ON a.Account_ID = ca.Account_ID
    WHERE ca.Customer_ID = p_customer_id;

    SELECT NVL(SUM(l.Loan_Amount - NVL((SELECT SUM(lp.Payment_Amount)
                                        FROM Loan_Payment lp
                                        WHERE lp.Loan_ID = l.Loan_ID), 0)), 0) INTO v_debts
    FROM Loan l
    WHERE l.Customer_ID = p_customer_id AND l.Approval_Status = 'APPROVED';

    RETURN v_assets - v_debts;
END fn_customer_net_balance;
/
SHOW ERRORS

COLUMN customer_name FORMAT A25
SELECT Customer_ID, First_Name || ' ' || Last_Name AS customer_name, fn_customer_net_balance(Customer_ID) AS net_balance
FROM Customer
ORDER BY Customer_ID;

SPOOL OFF
