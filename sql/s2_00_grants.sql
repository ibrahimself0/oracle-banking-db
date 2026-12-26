-- Manual DBA step on a prepared database, before connecting as HOMEWORKU.
-- Point 5 creates a view. Points 9 and 10 use SQL*Plus AUTOTRACE.
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
WHENEVER OSERROR EXIT FAILURE ROLLBACK
SET SQLBLANKLINES ON
DECLARE
    v_count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_count FROM dba_roles WHERE role = 'PLUSTRACE';
    IF v_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20101, 'PLUSTRACE unavailable. Ask the DBA to prepare the SQL*Plus role.');
    END IF;
END;
/
GRANT CREATE PROCEDURE, CREATE TRIGGER, CREATE SEQUENCE, CREATE VIEW TO homeworku;
GRANT PLUSTRACE TO homeworku;
