-- SHOW ERRORS alone does not fail SQL*Plus when a stored object is INVALID.
SELECT name, type, line, position, text FROM user_errors
WHERE attribute = 'ERROR' ORDER BY name, sequence;
DECLARE
    v_invalid NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_invalid FROM user_objects WHERE status = 'INVALID';
    IF v_invalid > 0 THEN
        RAISE_APPLICATION_ERROR(-20108, 'Compilation failed. Check USER_ERRORS before continuing.');
    END IF;
END;
/
