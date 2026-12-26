-- Post-install checks for the supplied seed and bulk data, before manual tests.
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET SERVEROUTPUT ON
DECLARE
    v_count NUMBER;
    PROCEDURE expect(p_label VARCHAR2, p_actual NUMBER, p_expected NUMBER) IS
    BEGIN
        IF p_actual IS NULL OR p_actual <> p_expected THEN
            RAISE_APPLICATION_ERROR(-20109, p_label || ': expected ' || p_expected ||
                                    ', got ' || NVL(TO_CHAR(p_actual), 'NULL'));
        END IF;
        DBMS_OUTPUT.PUT_LINE(p_label || ' = ' || p_actual);
    END;
BEGIN
    SELECT COUNT(*) INTO v_count FROM user_objects WHERE status = 'INVALID';
    expect('Invalid objects', v_count, 0);
    SELECT COUNT(*) INTO v_count FROM user_objects
    WHERE object_name IN ('FN_CUSTOMER_NET_BALANCE','SEQ_TRANSACTIONS','SP_TRANSFER',
                          'TRG_TRX_CARD_CHECK','TRG_LOAN_PAYMENT','VW_LOAN_PAYMENTS',
                          'TRG_VW_LOAN_PAYMENTS','AUDIT_LOG','SEQ_AUDIT_LOG',
                          'AUDIT_JSON_STRING','AUDIT_JSON_NUMBER','AUDIT_ACCOUNT_JSON',
                          'WRITE_AUDIT_LOG','TRG_AUDIT_ACCOUNT')
      AND status = 'VALID';
    expect('Valid business objects', v_count, 14);
    SELECT COUNT(*) INTO v_count FROM user_triggers
    WHERE trigger_name IN ('TRG_TRX_CARD_CHECK','TRG_LOAN_PAYMENT',
                           'TRG_VW_LOAN_PAYMENTS','TRG_AUDIT_ACCOUNT') AND status = 'ENABLED';
    expect('Enabled triggers', v_count, 4);
    SELECT COUNT(*) INTO v_count FROM user_indexes
    WHERE index_name IN ('IDX_LOAN_CUSTOMER_COV','IDX_LP_CUSTOMER_LOAN_COV',
                         'IDX_LP_LATE_REPORT_COV','IDX_CUSTOMER_NAME_COV') AND status = 'VALID';
    expect('Performance indexes', v_count, 4);

    SELECT COUNT(*) INTO v_count FROM Customer;
    expect('Customers', v_count, 1008);
    SELECT COUNT(*) INTO v_count FROM Loan;
    expect('Loans', v_count, 2006);
    SELECT COUNT(*) INTO v_count FROM Loan_Payment;
    expect('Payments', v_count, 80013);
    SELECT COUNT(*) INTO v_count FROM loan_payment
    WHERE payment_id BETWEEN 100000 AND 179999 AND payment_status = 'LATE'
      AND late_fee > 0 AND payment_date > account_cut_off_date;
    expect('Late bulk payments with a fee', v_count, 20000);
    SELECT COUNT(*) INTO v_count FROM Loan_Payment WHERE payment_id IN (1000, 1001);
    expect('Manual test payments during installation', v_count, 0);
    SELECT COUNT(*) INTO v_count FROM Transactions;
    expect('Transactions', v_count, 1020);
    SELECT MAX(transaction_id) INTO v_count FROM Transactions;
    expect('Max transaction ID', v_count, 100999);
    SELECT COUNT(*) INTO v_count FROM user_sequences
    WHERE sequence_name = 'SEQ_TRANSACTIONS' AND last_number > 100999;
    expect('Transaction sequence above seed IDs', v_count, 1);
    SELECT COUNT(*) INTO v_count FROM Account
    WHERE (account_id = 101 AND balance = 12500) OR (account_id = 102 AND balance = 4800)
       OR (account_id = 104 AND balance = 21000) OR (account_id = 107 AND balance = 6100);
    expect('Unchanged test accounts', v_count, 4);
    SELECT COUNT(*) INTO v_count FROM Audit_Log;
    expect('Financial audit rows during installation', v_count, 0);
    SELECT COUNT(*) INTO v_count FROM vw_loan_payments WHERE customer_id = 100000;
    expect('Point 9 payments for 100000', v_count, 80);
    SELECT COUNT(*) INTO v_count FROM (
        SELECT l.loan_id, l.customer_id
        FROM Loan_Payment lp JOIN Loan l
          ON l.loan_id = lp.loan_id AND l.customer_id = lp.customer_id
        WHERE lp.payment_status = 'LATE' AND lp.late_fee > 0
          AND lp.payment_date > lp.account_cut_off_date
        GROUP BY l.loan_id, l.customer_id
    );
    expect('Point 10 report rows', v_count, 2003);
END;
/
SELECT tablespace_name, ROUND(bytes/1048576,3) AS used_mb,
       ROUND((max_bytes-bytes)/1048576,3) AS free_mb
FROM user_ts_quotas WHERE tablespace_name = 'HOMEWORKTS';
DEFINE verified_ok = YES
