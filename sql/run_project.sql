-- Oracle 11g XE / SQL*Plus. Run as HOMEWORKU from a new results directory.
-- Requires a prepared, empty HOMEWORKU schema. For inspection use check_project.sql.
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET SQLBLANKLINES ON
SET DEFINE ON
SET VERIFY OFF
SET AUTOTRACE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET ARRAYSIZE 100
SET TRIMSPOOL ON

-- Fail closed even if SQL*Plus reports a missing include as SP2-0310.
DEFINE checks_ok = NO
DEFINE install_ok = NO
@@install_preflight.sql
BEGIN
    IF '&checks_ok' <> 'YES' OR '&install_ok' <> 'YES' THEN
        RAISE_APPLICATION_ERROR(-20110, 'Preflight did not finish. Check the project files.');
    END IF;
END;
/
UNDEFINE checks_ok
UNDEFINE install_ok

PROMPT ===== Schema, initial snapshots and bulk history =====
@@10_schema.sql
@@11_seed.sql
SET DEFINE ON
@@12_bulk_seed.sql

PROMPT ===== Section 2: install business logic after loading history =====
@@s2_01_net_balance.sql
@@check_compilation.sql
@@s2_02_transfer.sql
@@check_compilation.sql
@@s2_03_card_trigger.sql
@@check_compilation.sql
@@s2_04_loan_payment.sql
@@check_compilation.sql
@@s2_05_loan_payment_view.sql
@@check_compilation.sql
@@s2_06_audit_log.sql
@@check_compilation.sql
@@s2_07_balance_increase.sql
@@s2_08_cardinality.sql

PROMPT ===== Plans and measurements before either set of indexes =====
SET DEFINE ON
@@s2_09_10_before_indexes.sql
@@s2_09_10_before_indexes_stats.sql
@@s2_09_loan_payments.sql
@@s2_10_late_loan_report.sql after_s2_09
@@s2_10_covering_indexes.sql
@@s2_10_late_loan_report.sql after_s2_10

SPOOL install.log CREATE
DEFINE verified_ok = NO
@@verify_project.sql
BEGIN
    IF '&verified_ok' <> 'YES' THEN
        RAISE_APPLICATION_ERROR(-20111, 'Post-install checks did not finish.');
    END IF;
END;
/
UNDEFINE verified_ok
PROMPT BANK_PROJECT_INSTALL_OK
SPOOL OFF
EXIT SUCCESS ROLLBACK
