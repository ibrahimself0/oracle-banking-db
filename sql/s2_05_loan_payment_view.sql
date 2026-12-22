-- =====================================================
-- Section 2 - Point 5
-- Complex View and INSTEAD OF Trigger
-- Oracle Database 11g
-- Run as HOMEWORKU
-- =====================================================

CREATE OR REPLACE VIEW vw_loan_payments AS
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    l.loan_id,
    l.loan_amount,
    l.approval_status,
    lp.payment_id,
    lp.account_id,
    lp.payment_date,
    lp.payment_amount,
    lp.remaining_balance,
    lp.payment_status,
    lp.late_fee,
    lp.account_cut_off_date
FROM Customer c
JOIN Loan l
    ON c.customer_id = l.customer_id
JOIN Loan_Payment lp
    ON l.loan_id = lp.loan_id
    AND c.customer_id = lp.customer_id;
    -- =====================================================
-- INSTEAD OF INSERT Trigger
-- Redirects inserts from the view to Loan_Payment
-- Reuses the Point 4 trigger for balance calculations
-- =====================================================

CREATE OR REPLACE TRIGGER trg_vw_loan_payments
INSTEAD OF INSERT ON vw_loan_payments
FOR EACH ROW
BEGIN
    INSERT INTO Loan_Payment (
        payment_id,
        loan_id,
        customer_id,
        account_id,
        payment_date,
        payment_amount,
        payment_status,
        late_fee,
        account_cut_off_date
    )
    VALUES (
        :NEW.payment_id,
        :NEW.loan_id,
        :NEW.customer_id,
        :NEW.account_id,
        :NEW.payment_date,
        :NEW.payment_amount,
        :NEW.payment_status,
        :NEW.late_fee,
        :NEW.account_cut_off_date
    );
END;
/
    