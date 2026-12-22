CREATE OR REPLACE TRIGGER trg_loan_payment
FOR INSERT ON Loan_Payment
COMPOUND TRIGGER

    TYPE t_paid_map IS TABLE OF NUMBER
        INDEX BY VARCHAR2(40);

    g_paid t_paid_map;

    BEFORE STATEMENT IS
    BEGIN
        LOCK TABLE Loan IN SHARE ROW EXCLUSIVE MODE;

        FOR r IN (
            SELECT loan_id,
                   SUM(payment_amount) AS total_paid
            FROM Loan_Payment
            GROUP BY loan_id
        ) LOOP
            g_paid(TO_CHAR(r.loan_id)) := r.total_paid;
        END LOOP;
    END BEFORE STATEMENT;

    BEFORE EACH ROW IS
        v_loan_amount NUMBER;
        v_customer_id NUMBER;
        v_status      VARCHAR2(10);
        v_paid        NUMBER;
        v_count       NUMBER;
        v_key         VARCHAR2(40);

    BEGIN
        -- 1. Get loan information
        SELECT loan_amount,
               customer_id,
               approval_status
        INTO v_loan_amount,
             v_customer_id,
             v_status
        FROM Loan
        WHERE loan_id = :NEW.loan_id;

        -- 2. Check loan approval
        IF v_status <> 'APPROVED' THEN
            RAISE_APPLICATION_ERROR(
                -20001, 'Loan is not approved'
            );
        END IF;

        -- 3. Check customer
        IF :NEW.customer_id IS NULL
           OR v_customer_id <> :NEW.customer_id THEN
            RAISE_APPLICATION_ERROR(
                -20002, 'Invalid loan customer'
            );
        END IF;

        -- 4. Check account ownership
        SELECT COUNT(*)
        INTO v_count
        FROM Customer_Account
        WHERE customer_id = :NEW.customer_id
          AND account_id = :NEW.account_id;

        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(
                -20003, 'Account does not belong to customer'
            );
        END IF;

        -- 5. Validate payment amount
        IF :NEW.payment_amount IS NULL
           OR :NEW.payment_amount <= 0 THEN
            RAISE_APPLICATION_ERROR(
                -20004, 'Invalid payment amount'
            );
        END IF;

        -- 6. Get previous payments
        v_key := TO_CHAR(:NEW.loan_id);

        IF g_paid.EXISTS(v_key) THEN
            v_paid := g_paid(v_key);
        ELSE
            v_paid := 0;
        END IF;

        -- 7. Calculate remaining balance
        :NEW.remaining_balance :=
            v_loan_amount - v_paid - :NEW.payment_amount;

        IF :NEW.remaining_balance < 0 THEN
            RAISE_APPLICATION_ERROR(
                -20005, 'Payment exceeds remaining loan'
            );
        END IF;

        -- 8. Deduct payment from account
        UPDATE Account
        SET balance = balance - :NEW.payment_amount
        WHERE account_id = :NEW.account_id
          AND balance >= :NEW.payment_amount;

        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(
                -20006, 'Insufficient account balance'
            );
        END IF;

        -- 9. Update total payments in memory
        g_paid(v_key) := v_paid + :NEW.payment_amount;

    END BEFORE EACH ROW;

END trg_loan_payment;
/