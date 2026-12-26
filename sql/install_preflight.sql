-- Read-only gate. Run before opening any output files or executing DDL.
@@check_project.sql
DECLARE
    v_count NUMBER;
BEGIN
    -- Section 1 may have created an index on SYSTEM.TEST_TABLE outside this schema.
    SELECT COUNT(*) INTO v_count
    FROM user_objects
    WHERE object_type IN ('TABLE','VIEW','SEQUENCE','FUNCTION','PROCEDURE',
                          'PACKAGE','TRIGGER','SYNONYM','MATERIALIZED VIEW')
      AND object_name <> 'PLAN_TABLE';
    IF v_count > 0 THEN
        RAISE_APPLICATION_ERROR(-20103,
            'Install stopped: HOMEWORKU is not empty. Use check_project.sql only.');
    END IF;

    SELECT COUNT(*) INTO v_count FROM user_users WHERE default_tablespace = 'HOMEWORKTS';
    IF v_count <> 1 THEN
        RAISE_APPLICATION_ERROR(-20104, 'HOMEWORKTS must be the default tablespace.');
    END IF;
    SELECT COUNT(*) INTO v_count FROM user_ts_quotas
    WHERE tablespace_name = 'HOMEWORKTS' AND max_bytes - NVL(bytes, 0) >= 64 * 1048576;
    IF v_count <> 1 THEN
        RAISE_APPLICATION_ERROR(-20105, 'Require at least 64 MB of free HOMEWORKTS quota before schema creation.');
    END IF;
    SELECT COUNT(*) INTO v_count FROM session_privs
    WHERE privilege IN ('CREATE SESSION','CREATE TABLE','CREATE PROCEDURE',
                        'CREATE VIEW','CREATE SEQUENCE','CREATE TRIGGER');
    IF v_count <> 6 THEN
        RAISE_APPLICATION_ERROR(-20106, 'Missing installation privileges. See the administrator grants.');
    END IF;
    SELECT COUNT(*) INTO v_count FROM session_roles WHERE role = 'PLUSTRACE';
    IF v_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20107, 'PLUSTRACE must be enabled. Check DBA grants and reconnect.');
    END IF;
END;
/
-- Exercise the required diagnostic views before any project DDL.
SELECT COUNT(*) AS plan_table_access FROM plan_table WHERE 1 = 0;
SELECT COUNT(*) AS stats_access FROM v$mystat WHERE 1 = 0;
SELECT COUNT(*) AS session_stats_access FROM v$sesstat WHERE 1 = 0;
SELECT COUNT(*) AS stat_names_access FROM v$statname WHERE 1 = 0;
PROMPT ===== Empty schema and installation prerequisites verified =====
DEFINE install_ok = YES
