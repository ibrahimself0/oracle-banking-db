-- =============================================================
-- 01_section1_setup.sql  -  Section 1, points 1..8 (corrected)
-- Run as:  sqlplus / as sysdba   then   @01_section1_setup.sql
-- Everything printed is also saved to section1_output.log
-- (use it for the "output" parts of the report).
-- Run 00_cleanup.sql first if you want a clean start.
-- =============================================================
-- Folder of the datafiles ON THIS MACHINE. Check it with:
--     SELECT file_name FROM dba_data_files;
-- and change the line below if your Oracle is installed elsewhere
-- (e.g. C:\oraclexe\app\oracle\oradata\XE).
DEFINE datadir = C:\ORACLEXE\APP\ORACLE\ORADATA\XE

SET VERIFY OFF
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
COLUMN file_name       FORMAT A60
COLUMN tablespace_name FORMAT A15
COLUMN name            FORMAT A55
COLUMN member          FORMAT A55
COLUMN status          FORMAT A12
COLUMN component       FORMAT A30
COLUMN resource_name   FORMAT A25
COLUMN limit           FORMAT A15
SPOOL section1_output.log

-- ---------- 1) Tablespace homeworkts: 1000MB, 3 datafiles, autoextend 10M up to 2000MB
SELECT file_name FROM dba_data_files;

CREATE TABLESPACE homeworkts
DATAFILE
  '&datadir\homeworkts01.dbf' SIZE 334M AUTOEXTEND ON NEXT 10M MAXSIZE 667M,
  '&datadir\homeworkts02.dbf' SIZE 333M AUTOEXTEND ON NEXT 10M MAXSIZE 667M,
  '&datadir\homeworkts03.dbf' SIZE 333M AUTOEXTEND ON NEXT 10M MAXSIZE 666M;

SELECT tablespace_name, file_name,
       bytes/1024/1024    AS size_mb,
       autoextensible,
       maxbytes/1024/1024 AS max_mb
FROM dba_data_files
WHERE tablespace_name = 'HOMEWORKTS';

-- ---------- 2) Check control files before opening the DB (MOUNT)
SHUTDOWN IMMEDIATE;
STARTUP MOUNT;
SELECT status FROM v$instance;
SELECT name, status FROM v$controlfile;
ALTER DATABASE OPEN;

-- ---------- 3) Actual size of each memory component
SELECT component, ROUND(current_size / 1024 / 1024, 2) AS current_mb
FROM v$memory_dynamic_components
WHERE current_size > 0;

-- ---------- 4) Temporary tablespace 200MB, database default
CREATE TEMPORARY TABLESPACE homework_temp
TEMPFILE '&datadir\homework_temp01.dbf' SIZE 200M;

ALTER DATABASE DEFAULT TEMPORARY TABLESPACE homework_temp;

SELECT tablespace_name, file_name, bytes/1024/1024 AS size_mb
FROM dba_temp_files
WHERE tablespace_name = 'HOMEWORK_TEMP';

-- ---------- 5) Profile homeworkpf
-- Required to enforce IDLE_TIME and SESSIONS_PER_USER (default is FALSE)
ALTER SYSTEM SET RESOURCE_LIMIT = TRUE SCOPE = BOTH;

CREATE PROFILE homeworkpf LIMIT
    PASSWORD_LIFE_TIME    30
    FAILED_LOGIN_ATTEMPTS 3
    PASSWORD_LOCK_TIME    1
    IDLE_TIME             15
    SESSIONS_PER_USER     2;

SELECT resource_name, limit
FROM dba_profiles
WHERE profile = 'HOMEWORKPF'
AND resource_name IN ('PASSWORD_LIFE_TIME','FAILED_LOGIN_ATTEMPTS',
                      'PASSWORD_LOCK_TIME','IDLE_TIME','SESSIONS_PER_USER');

-- ---------- 6) User homeworku: connect + create table only
CREATE USER homeworku
IDENTIFIED BY homework123
DEFAULT TABLESPACE homeworkts
QUOTA 100M ON homeworkts
PROFILE homeworkpf;

GRANT CREATE SESSION, CREATE TABLE TO homeworku;

-- ---------- 7) Role + test queries
CREATE TABLE system.test_table ( id NUMBER PRIMARY KEY, name VARCHAR2(50) );
CREATE ROLE homework_role;
GRANT CREATE SESSION, CREATE ANY INDEX TO homework_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON system.test_table TO homework_role;
GRANT homework_role TO homeworku;

INSERT INTO system.test_table VALUES (1, 'row from SYSTEM');
COMMIT;

-- Test queries: open a new session as homeworku so the role is enabled
CONNECT homeworku/homework123

SELECT * FROM session_roles;
SELECT * FROM role_sys_privs WHERE role = 'HOMEWORK_ROLE';
SELECT * FROM role_tab_privs WHERE role = 'HOMEWORK_ROLE';

SELECT * FROM system.test_table;
INSERT INTO system.test_table VALUES (2, 'from homeworku');
UPDATE system.test_table SET name = 'updated' WHERE id = 2;
DELETE FROM system.test_table WHERE id = 2;
COMMIT;

CREATE INDEX idx_test_name ON system.test_table(name);
SELECT index_name, table_owner, table_name FROM user_indexes;

-- Negative test: privilege NOT granted, must fail with ORA-01031
DROP TABLE system.test_table;

CONNECT / AS SYSDBA

-- ---------- 8) Force a redo log switch and show log status
SELECT l.group#, lf.member, l.status, l.bytes/1024/1024 AS size_mb
FROM v$log l JOIN v$logfile lf ON l.group# = lf.group#
ORDER BY l.group#;

ALTER SYSTEM SWITCH LOGFILE;

SELECT l.group#, lf.member, l.status, l.bytes/1024/1024 AS size_mb
FROM v$log l JOIN v$logfile lf ON l.group# = lf.group#
ORDER BY l.group#;

SPOOL OFF
SET ECHO OFF
PROMPT Done. Output saved in section1_output.log
