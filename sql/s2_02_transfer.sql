-- Section 2, point 2: internal money transfer
SET SERVEROUTPUT ON
SET LINESIZE 200
SPOOL s2_02_output.log

CREATE SEQUENCE seq_transactions START WITH 1000 INCREMENT BY 1;

CREATE OR REPLACE PROCEDURE sp_transfer (
    p_from_account IN Account.Account_ID%TYPE,
    p_to_account   IN Account.Account_ID%TYPE,
    p_amount       IN NUMBER,
    p_employee_id  IN Employee.Employee_ID%TYPE DEFAULT NULL
)
IS
    v_from_balance Account.Balance%TYPE;
    v_from_found   BOOLEAN := FALSE;
    v_to_found     BOOLEAN := FALSE;

    PROCEDURE lock_account (p_id IN NUMBER) IS
        v_balance Account.Balance%TYPE;
    BEGIN
        SELECT Balance INTO v_balance
        FROM Account
        WHERE Account_ID = p_id
        FOR UPDATE;

        IF p_id = p_from_account THEN
            v_from_balance := v_balance;
            v_from_found   := TRUE;
        ELSE
            v_to_found := TRUE;
        END IF;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN NULL;
        END lock_account;
BEGIN
    IF p_amount IS NULL OR p_amount <= 0 OR p_amount <> ROUND(p_amount, 2) THEN
        RAISE_APPLICATION_ERROR(-20010, 'Invalid amount');
    END IF;
    
    IF p_from_account IS NULL OR p_to_account IS NULL THEN
        RAISE_APPLICATION_ERROR(-20011, 'Account id is required');
    END IF;
    
    IF p_from_account = p_to_account THEN
        RAISE_APPLICATION_ERROR(-20012, 'Sender and receiver must be different');
    END IF;

    lock_account(LEAST(p_from_account, p_to_account));
    lock_account(GREATEST(p_from_account, p_to_account));

    IF NOT v_from_found THEN
        RAISE_APPLICATION_ERROR(-20013, 'Sender account not found');
    END IF;
    
    IF NOT v_to_found THEN
        RAISE_APPLICATION_ERROR(-20014, 'Receiver account not found');
    END IF;
    
    IF v_from_balance < p_amount THEN
        RAISE_APPLICATION_ERROR(-20015, 'Insufficient balance');
    END IF;

    UPDATE Account SET Balance = Balance - p_amount WHERE Account_ID = p_from_account;
    UPDATE Account SET Balance = Balance + p_amount WHERE Account_ID = p_to_account;

    INSERT INTO Transactions (Transaction_ID, Transaction_Date, Transaction_Type, Amount,
                              Description, Sender_Account_ID, Receiver_Account_ID, Employee_ID)
    VALUES (seq_transactions.NEXTVAL, SYSDATE, 'TRANSFER', p_amount,
            'Internal transfer', p_from_account, p_to_account, p_employee_id);

    COMMIT;
    
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END sp_transfer;
/
SHOW ERRORS

-- ---------- tests ----------
SELECT Account_ID, Balance FROM Account WHERE Account_ID IN (101, 102) ORDER BY 1;
EXEC sp_transfer(101, 102, 100)
SELECT Account_ID, Balance FROM Account WHERE Account_ID IN (101, 102) ORDER BY 1;

EXEC sp_transfer(101, 102, -5)
EXEC sp_transfer(101, 101, 10)
EXEC sp_transfer(101, 102, 999999)
EXEC sp_transfer(999, 102, 10)
EXEC sp_transfer(101, 999, 10)

SELECT Transaction_ID, Amount, Sender_Account_ID, Receiver_Account_ID
FROM Transactions WHERE Transaction_ID >= 1000 ORDER BY 1;

SPOOL OFF