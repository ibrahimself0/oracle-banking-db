-- =============================================================
-- 00_inspect.sql  (READ ONLY - changes nothing)
-- Run as:  sqlplus / as sysdba   then   @00_inspect.sql
-- Shows what already exists in the database from older attempts.
-- =============================================================
SET LINESIZE 200
SET PAGESIZE 100
COLUMN username        FORMAT A25
COLUMN account_status  FORMAT A20
COLUMN default_ts      FORMAT A15
COLUMN profile         FORMAT A15
COLUMN tablespace_name FORMAT A20
COLUMN file_name       FORMAT A65
COLUMN owner           FORMAT A10
COLUMN object_name     FORMAT A30
COLUMN object_type     FORMAT A15
COLUMN role            FORMAT A30

PROMPT ===== 1) Users (newest first) - anything recent is probably yours =====
SELECT username, account_status, default_tablespace AS default_ts, profile,
       TO_CHAR(created, 'YYYY-MM-DD HH24:MI') AS created
FROM dba_users
ORDER BY created DESC;

PROMPT ===== 2) Tablespaces (XE defaults: SYSTEM, SYSAUX, UNDOTBS1, TEMP, USERS) =====
SELECT tablespace_name, contents, status FROM dba_tablespaces ORDER BY tablespace_name;

PROMPT ===== 3) Data files and temp files =====
SELECT tablespace_name, file_name, bytes/1024/1024 AS size_mb FROM dba_data_files
UNION ALL
SELECT tablespace_name, file_name, bytes/1024/1024 FROM dba_temp_files
ORDER BY 1;

PROMPT ===== 4) Default temporary tablespace of the database =====
SELECT property_value AS default_temp_ts
FROM database_properties
WHERE property_name = 'DEFAULT_TEMP_TABLESPACE';

PROMPT ===== 5) Profiles (XE defaults: DEFAULT, MONITORING_PROFILE) =====
SELECT DISTINCT profile FROM dba_profiles ORDER BY profile;

PROMPT ===== 6) Roles (newest first) - anything recent is probably yours =====
SELECT * FROM (
  SELECT name AS role, TO_CHAR(ctime, 'YYYY-MM-DD HH24:MI') AS created
  FROM sys.user$
  WHERE type# = 0
  ORDER BY ctime DESC
) WHERE ROWNUM <= 15;

PROMPT ===== 7) Newest 40 objects created in SYS / SYSTEM schemas =====
PROMPT (when you work as "/ as sysdba" anything you create without a schema prefix lands in SYS)
SELECT * FROM (
  SELECT owner, object_name, object_type,
         TO_CHAR(created, 'YYYY-MM-DD HH24:MI') AS created
  FROM dba_objects
  WHERE owner IN ('SYS', 'SYSTEM')
  ORDER BY created DESC
) WHERE ROWNUM <= 40;

PROMPT ===== 8) RESOURCE_LIMIT parameter =====
SELECT name, value FROM v$parameter WHERE name = 'resource_limit';
