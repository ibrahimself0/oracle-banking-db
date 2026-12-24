-- Section 2, point 11: deadlock between two opposite transfers
-- ================= PART 1: the problem =================
-- [A1]  500 from 101 to 102, first half
UPDATE Account SET Balance = Balance - 500 
WHERE Account_ID = 101;

-- [B1]  300 from 102 to 101, first half
UPDATE Account SET Balance = Balance - 300 
WHERE Account_ID = 102;

-- [A2]  waits for B
UPDATE Account SET Balance = Balance + 500 
WHERE Account_ID = 102;

-- [C1]  run now: who is blocking whom (see query below)
-- [B2]  closes the cycle -> one window gets ORA-00060
UPDATE Account SET Balance = Balance + 300 
WHERE Account_ID = 101;
-- then type ROLLBACK; in the window that got the error, then in the other one

-- ================= Detection (window C) =================
SELECT sid, serial#, username, blocking_session, event, seconds_in_wait
FROM v$session
WHERE blocking_session IS NOT NULL;

SELECT s.sid, s.serial#, s.username, o.object_name, l.locked_mode
FROM v$locked_object l JOIN v$session s   ON s.sid = l.session_id JOIN dba_objects o ON o.object_id = l.object_id;

-- trace file written by Oracle for ORA-00060
SELECT value 
FROM v$diag_info 
WHERE name = 'Default Trace File';

SELECT value 
FROM v$diag_info 
WHERE name = 'Diag Trace';

-- ================= PART 2: the fix (same order of locking) =================
-- [A1]  A holds the smaller account
SELECT Balance 
FROM Account 
WHERE Account_ID = 101 FOR UPDATE;

-- [B1]  B waits on 101 and holds nothing else
EXEC sp_transfer(102, 101, 300)

-- [A2]  A finishes and commits, then B continues by itself
EXEC sp_transfer(101, 102, 500)

-- [check] from the seed values: 101 = 12300 , 102 = 5000
SELECT Account_ID, Balance 
FROM Account 
WHERE Account_ID IN (101, 102) 
ORDER BY 1;