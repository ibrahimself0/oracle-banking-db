-- Manual only. Use a fresh session. Expected errors must not commit the valid test.
WHENEVER SQLERROR CONTINUE NONE
SAVEPOINT test_cards;
-- 1) valid: card 1 on account 101
INSERT INTO Transactions (Transaction_ID, Transaction_Type, Amount, Sender_Account_ID, Card_ID)
VALUES (seq_transactions.NEXTVAL, 'WITHDRAWAL', 10, 101, 1);

-- 2) blocked card -> ORA-20021
INSERT INTO Transactions (Transaction_ID, Transaction_Type, Amount, Sender_Account_ID, Card_ID)
VALUES (seq_transactions.NEXTVAL, 'WITHDRAWAL', 10, 103, 4);

-- 3) expired card -> ORA-20021 (status EXPIRED)
INSERT INTO Transactions (Transaction_ID, Transaction_Type, Amount, Sender_Account_ID, Card_ID)
VALUES (seq_transactions.NEXTVAL, 'WITHDRAWAL', 10, 105, 5);

-- 4) card of another account -> ORA-20023
INSERT INTO Transactions (Transaction_ID, Transaction_Type, Amount, Sender_Account_ID, Card_ID)
VALUES (seq_transactions.NEXTVAL, 'WITHDRAWAL', 10, 102, 1);

ROLLBACK TO test_cards;
