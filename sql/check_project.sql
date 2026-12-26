-- READ ONLY. Connect as HOMEWORKU in a fresh SQL*Plus session.
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET ECHO OFF
SET VERIFY OFF
SET SQLBLANKLINES ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 180
SET PAGESIZE 100
SET DEFINE ON
SHOW USER

BEGIN
    IF USER <> 'HOMEWORKU' OR SYS_CONTEXT('USERENV','CURRENT_SCHEMA') <> USER THEN
        RAISE_APPLICATION_ERROR(-20102, 'Connect directly as HOMEWORKU in its own schema.');
    END IF;
END;
/

PROMPT ===== Current schema (inspection only) =====
SELECT object_type, status, COUNT(*) AS object_count
FROM user_objects
GROUP BY object_type, status ORDER BY 1, 2;

SELECT tablespace_name, ROUND(bytes/1048576,3) AS used_mb,
       ROUND(max_bytes/1048576,3) AS quota_mb,
       ROUND((max_bytes-bytes)/1048576,3) AS free_mb
FROM user_ts_quotas WHERE tablespace_name = 'HOMEWORKTS';

PROMPT ===== Missing effective system privileges =====
SELECT column_value AS missing_privilege
FROM TABLE(sys.odcivarchar2list('CREATE SESSION', 'CREATE TABLE', 'CREATE PROCEDURE',
                                'CREATE TRIGGER', 'CREATE SEQUENCE', 'CREATE VIEW'))
MINUS SELECT privilege FROM session_privs;

SELECT COUNT(*) AS plustrace_enabled FROM session_roles WHERE role = 'PLUSTRACE';
SELECT table_name, index_name, status
FROM user_indexes WHERE table_name IN ('CUSTOMER','LOAN','LOAN_PAYMENT')
ORDER BY 1, 2;

-- A clean schema has no bank tables. Avoid static references to missing tables.
DECLARE
    v_count NUMBER;
    v_101 NUMBER;
    v_102 NUMBER;
    v_104 NUMBER;
    v_107 NUMBER;
BEGIN
    FOR t IN (SELECT table_name FROM user_tables
              WHERE table_name IN ('CUSTOMER','ACCOUNT','LOAN','LOAN_PAYMENT','TRANSACTIONS')
              ORDER BY table_name) LOOP
        EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ' || t.table_name INTO v_count;
        DBMS_OUTPUT.PUT_LINE(t.table_name || ' rows = ' || v_count);
        IF t.table_name = 'ACCOUNT' THEN
            EXECUTE IMMEDIATE
                'SELECT MAX(CASE WHEN account_id=101 THEN balance END),
                        MAX(CASE WHEN account_id=102 THEN balance END),
                        MAX(CASE WHEN account_id=104 THEN balance END),
                        MAX(CASE WHEN account_id=107 THEN balance END) FROM Account'
            INTO v_101, v_102, v_104, v_107;
            DBMS_OUTPUT.PUT_LINE('Balances 101=' || v_101 || ' 102=' || v_102 ||
                                 ' 104=' || v_104 || ' 107=' || v_107);
        ELSIF t.table_name = 'TRANSACTIONS' THEN
            EXECUTE IMMEDIATE 'SELECT MAX(transaction_id) FROM Transactions' INTO v_count;
            DBMS_OUTPUT.PUT_LINE('Max transaction ID = ' || v_count);
        END IF;
    END LOOP;
END;
/
PROMPT ===== Inspection complete =====
DEFINE checks_ok = YES
