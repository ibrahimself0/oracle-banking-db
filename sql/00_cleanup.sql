-- =============================================================
-- 00_cleanup.sql  (DESTRUCTIVE - drops everything the project creates)
-- Run as:  sqlplus / as sysdba   then   @00_cleanup.sql
-- Safe to run many times: "does not exist" errors are ignored.
-- Close every session connected as HOMEWORKU first (SQL Developer too),
-- otherwise DROP USER fails with ORA-01940.
-- =============================================================
WHENEVER SQLERROR CONTINUE
SET ECHO ON

-- 1) give the database back its original default temp tablespace
--    (a tablespace that is the DB default cannot be dropped)
ALTER DATABASE DEFAULT TEMPORARY TABLESPACE temp;

-- 2) user + everything it owns (tables, indexes, ...)
DROP USER homeworku CASCADE;

-- 3) role and the test table of point 7
DROP ROLE homework_role;
DROP TABLE system.test_table PURGE;

-- 4) tablespaces + their files on disk
DROP TABLESPACE homework_temp INCLUDING CONTENTS AND DATAFILES;
DROP TABLESPACE homeworkts    INCLUDING CONTENTS AND DATAFILES;

-- 5) profile (CASCADE moves any user still using it to DEFAULT)
DROP PROFILE homeworkpf CASCADE;

-- 6) optional: put RESOURCE_LIMIT back to its default
-- ALTER SYSTEM SET RESOURCE_LIMIT = FALSE SCOPE = BOTH;

SET ECHO OFF
PROMPT Cleanup finished. Run @00_inspect.sql again to confirm nothing is left.
