-- Section 2 - Point 6
-- General Audit Log Table

CREATE TABLE Audit_Log (
    audit_id       NUMBER(10) PRIMARY KEY,
    table_name     VARCHAR2(128) NOT NULL,
    operation_type VARCHAR2(10) NOT NULL,
    old_data       CLOB,
    new_data       CLOB,
    changed_by     VARCHAR2(128) NOT NULL,
    operation_time TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,

    CONSTRAINT chk_audit_operation
        CHECK (operation_type IN ('INSERT', 'UPDATE', 'DELETE'))
);
-- Sequence for generating audit IDs

CREATE SEQUENCE seq_audit_log
    START WITH 1
    INCREMENT BY 1
    NOCYCLE
    NOCACHE;
    -- Helper function for JSON string values

CREATE OR REPLACE FUNCTION audit_json_string (
    p_value IN VARCHAR2
)
RETURN VARCHAR2
IS
    v_value VARCHAR2(32767);
BEGIN
    IF p_value IS NULL THEN
        RETURN 'null';
    END IF;

    v_value := REPLACE(p_value, '\', '\\');
    v_value := REPLACE(v_value, '"', '\"');

    FOR i IN 0 .. 31 LOOP
        v_value := REPLACE(
            v_value,
            CHR(i),
            '\u00' || LPAD(TO_CHAR(i, 'FMXX'), 2, '0')
        );
    END LOOP;

    RETURN '"' || v_value || '"';
END;
/

-- Helper function for JSON numeric values

CREATE OR REPLACE FUNCTION audit_json_number (
    p_value IN NUMBER
)
RETURN VARCHAR2
IS
BEGIN
    IF p_value IS NULL THEN
        RETURN 'null';
    END IF;

    RETURN TO_CHAR(
        p_value,
        'TM9',
        'NLS_NUMERIC_CHARACTERS=''.,'''
    );
END;
/
-- Convert an Account record into JSON

CREATE OR REPLACE FUNCTION audit_account_json (
    p_account_id     IN NUMBER,
    p_account_number IN VARCHAR2,
    p_account_type   IN VARCHAR2,
    p_balance        IN NUMBER,
    p_opening_date   IN DATE,
    p_branch_id      IN NUMBER
)
RETURN CLOB
IS
BEGIN
    RETURN
        '{' ||
        '"account_id":' ||
            audit_json_number(p_account_id) || ',' ||

        '"account_number":' ||
            audit_json_string(p_account_number) || ',' ||

        '"account_type":' ||
            audit_json_string(p_account_type) || ',' ||

        '"balance":' ||
            audit_json_number(p_balance) || ',' ||

        '"opening_date":' ||
            audit_json_string(
                TO_CHAR(p_opening_date, 'YYYY-MM-DD"T"HH24:MI:SS')
            ) || ',' ||

        '"branch_id":' ||
            audit_json_number(p_branch_id) ||
        '}';
END;
/

-- General procedure for writing audit records

CREATE OR REPLACE PROCEDURE write_audit_log (
    p_table_name     IN VARCHAR2,
    p_operation_type IN VARCHAR2,
    p_old_data       IN CLOB,
    p_new_data       IN CLOB
)
IS
BEGIN
    INSERT INTO Audit_Log (
        audit_id,
        table_name,
        operation_type,
        old_data,
        new_data,
        changed_by,
        operation_time
    )
    VALUES (
        seq_audit_log.NEXTVAL,
        UPPER(p_table_name),
        UPPER(p_operation_type),
        p_old_data,
        p_new_data,
        SYS_CONTEXT('USERENV', 'SESSION_USER'),
        SYSTIMESTAMP
    );
END write_audit_log;
/

-- Audit trigger for Account table

CREATE OR REPLACE TRIGGER trg_audit_account
AFTER INSERT OR UPDATE OR DELETE ON Account
FOR EACH ROW
DECLARE
    v_old_data CLOB;
    v_new_data CLOB;
    v_operation VARCHAR2(10);
BEGIN

    -- Determine operation type
    IF INSERTING THEN
        v_operation := 'INSERT';
    ELSIF UPDATING THEN
        v_operation := 'UPDATE';
    ELSIF DELETING THEN
        v_operation := 'DELETE';
    END IF;

    -- Capture old data
    IF UPDATING OR DELETING THEN
        v_old_data := audit_account_json(
            :OLD.account_id,
            :OLD.account_number,
            :OLD.account_type,
            :OLD.balance,
            :OLD.opening_date,
            :OLD.branch_id
        );
    END IF;

    -- Capture new data
    IF INSERTING OR UPDATING THEN
        v_new_data := audit_account_json(
            :NEW.account_id,
            :NEW.account_number,
            :NEW.account_type,
            :NEW.balance,
            :NEW.opening_date,
            :NEW.branch_id
        );
    END IF;

    -- Write audit record
    write_audit_log(
        'ACCOUNT',
        v_operation,
        v_old_data,
        v_new_data
    );

END trg_audit_account;
/
