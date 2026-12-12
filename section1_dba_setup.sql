DEFINE data_dir = 'C:\oraclexe\app\oracle\oradata\XE'

SET LINESIZE 200
SET PAGESIZE 100
SET VERIFY OFF

-- 1.2
SHUTDOWN IMMEDIATE;
STARTUP MOUNT;

SELECT status FROM v$instance;
SELECT name, status FROM v$controlfile;

ALTER DATABASE OPEN;

-- 1.1
CREATE TABLESPACE homeworkts
DATAFILE
    '&data_dir\homeworkts01.dbf' SIZE 334M AUTOEXTEND ON NEXT 10M MAXSIZE 667M,
    '&data_dir\homeworkts02.dbf' SIZE 333M AUTOEXTEND ON NEXT 10M MAXSIZE 667M,
    '&data_dir\homeworkts03.dbf' SIZE 333M AUTOEXTEND ON NEXT 10M MAXSIZE 666M;

SELECT tablespace_name,
       file_name,
       bytes/1024/1024 AS size_mb,
       autoextensible,
       maxbytes/1024/1024 AS max_mb
FROM dba_data_files
WHERE tablespace_name = 'HOMEWORKTS';

-- 1.4
CREATE TEMPORARY TABLESPACE homework_temp
TEMPFILE '&data_dir\homework_temp01.dbf'
SIZE 200M;

ALTER DATABASE DEFAULT TEMPORARY TABLESPACE homework_temp;

SELECT property_name, property_value
FROM database_properties
WHERE property_name = 'DEFAULT_TEMP_TABLESPACE';

SELECT tablespace_name, file_name, bytes/1024/1024 AS size_mb
FROM dba_temp_files
WHERE tablespace_name = 'HOMEWORK_TEMP';

-- 1.5
CREATE PROFILE homeworkpf LIMIT
    PASSWORD_LIFE_TIME 30
    FAILED_LOGIN_ATTEMPTS 3
    PASSWORD_LOCK_TIME 1
    IDLE_TIME 15
    SESSIONS_PER_USER 2;

ALTER SYSTEM SET RESOURCE_LIMIT = TRUE SCOPE=BOTH;

SELECT profile, resource_name, limit
FROM dba_profiles
WHERE profile = 'HOMEWORKPF'
  AND limit <> 'DEFAULT';

-- 1.3
SELECT component,
       ROUND(current_size / 1024 / 1024, 2) AS current_mb
FROM v$memory_dynamic_components
WHERE current_size > 0;

-- 1.8
ALTER SYSTEM SWITCH LOGFILE;

SELECT l.group#,
       lf.member,
       l.status,
       l.bytes / 1024 / 1024 AS size_mb
FROM v$log l
JOIN v$logfile lf ON l.group# = lf.group#
ORDER BY l.group#;

-- 1.6
CREATE USER homeworku
IDENTIFIED BY homework123
DEFAULT TABLESPACE homeworkts
QUOTA 100M ON homeworkts
PROFILE homeworkpf;

GRANT CREATE SESSION, CREATE TABLE TO homeworku;

SELECT username, default_tablespace, profile
FROM dba_users
WHERE username = 'HOMEWORKU';

SELECT tablespace_name, max_bytes / 1024 / 1024 AS quota_mb
FROM dba_ts_quotas
WHERE username = 'HOMEWORKU';

SELECT grantee, privilege
FROM dba_sys_privs
WHERE grantee = 'HOMEWORKU';

-- 1.7
CREATE TABLE system.test_table (
    id NUMBER PRIMARY KEY,
    name VARCHAR2(50)
);

CREATE ROLE homework_role;

GRANT CREATE SESSION, CREATE ANY INDEX TO homework_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON system.test_table TO homework_role;
GRANT homework_role TO homeworku;

CONNECT homeworku/homework123;

INSERT INTO system.test_table VALUES (1, 'Damascus');
SELECT * FROM system.test_table;
UPDATE system.test_table SET name = 'Main Branch' WHERE id = 1;
DELETE FROM system.test_table WHERE id = 1;
COMMIT;

CREATE INDEX idx_test_name ON system.test_table(name);

CONNECT / AS SYSDBA;
