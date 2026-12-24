-- Section 2, point 3: validate any transaction made with a bank card
SET SERVEROUTPUT ON
SET LINESIZE 200
SPOOL s2_03_output.log

CREATE OR REPLACE TRIGGER trg_trx_card_check
BEFORE INSERT OR UPDATE OF Card_ID, Sender_Account_ID ON Transactions
FOR EACH ROW
WHEN (NEW.Card_ID IS NOT NULL)
DECLARE
    v_status  Card.Card_Status%TYPE;
    v_expiry  Card.Expiration_Date%TYPE;
    v_account Card.Account_ID%TYPE;
BEGIN
    BEGIN
        SELECT Card_Status, Expiration_Date, Account_ID INTO v_status, v_expiry, v_account
        FROM Card
        WHERE Card_ID = :NEW.Card_ID;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20020, 'Card not found');
    END;

    IF v_status <> 'ACTIVE' THEN
        RAISE_APPLICATION_ERROR(-20021, 'Card is not active: ' || v_status);
    END IF;
    
    IF v_expiry < TRUNC(:NEW.Transaction_Date) THEN
        RAISE_APPLICATION_ERROR(-20022, 'Card is expired');
    END IF;
    
    IF v_account <> :NEW.Sender_Account_ID THEN
        RAISE_APPLICATION_ERROR(-20023, 'Card does not belong to this account');
    END IF;
END;
/
SHOW ERRORS

-- ---------- tests (ROLLBACK at the end, nothing is kept) ----------
-- 1) valid: card 1 on account 101  -> succeeds
INSERT INTO Transactions (Transaction_ID, Transaction_Type, Amount, Sender_Account_ID, Card_ID)
VALUES (seq_transactions.NEXTVAL, 'WITHDRAWAL', 10, 101, 1);

-- 2) blocked card                  -> ORA-20021
INSERT INTO Transactions (Transaction_ID, Transaction_Type, Amount, Sender_Account_ID, Card_ID)
VALUES (seq_transactions.NEXTVAL, 'WITHDRAWAL', 10, 103, 4);

-- 3) expired card                  -> ORA-20021 (status EXPIRED)
INSERT INTO Transactions (Transaction_ID, Transaction_Type, Amount, Sender_Account_ID, Card_ID)
VALUES (seq_transactions.NEXTVAL, 'WITHDRAWAL', 10, 105, 5);

-- 4) card of another account       -> ORA-20023
INSERT INTO Transactions (Transaction_ID, Transaction_Type, Amount, Sender_Account_ID, Card_ID)
VALUES (seq_transactions.NEXTVAL, 'WITHDRAWAL', 10, 102, 1);

ROLLBACK;

SPOOL OFF