# تقرير مشروع قواعد المعطيات (2)

**نظام مصرفي متكامل —Oracle Database 11g XE**

## القسم الأول: إدارة وتهيئة قاعدة البيانات (DBA Setup)

### 1. إنشاء مساحة التخزين (Tablespace:homeworkts)

**التعليمة (SQL /Command):**

```sql
SELECT file_name FROM dba_data_files;
CREATE TABLESPACE homeworkts
DATAFILE
'C:\oraclexe\app\oracle\oradata\XE\homeworkts01.dbf' SIZE 334M AUTOEXTEND ON NEXT 10M MAXSIZE 667M,
'C:\oraclexe\app\oracle\oradata\XE\homeworkts02.dbf' SIZE 333M AUTOEXTEND ON NEXT 10M MAXSIZE 667M,
'C:\oraclexe\app\oracle\oradata\XE\homeworkts03.dbf' SIZE 333M AUTOEXTEND ON NEXT 10M MAXSIZE 666M;

SELECT tablespace_name,
       file_name,
       bytes/1024/1024 AS size_mb,
       autoextensible,
       maxbytes/1024/1024 AS max_mb
FROM dba_data_files
WHERE tablespace_name = 'HOMEWORKTS';

```

**التوضيح:**

أولاً نعرف مكان تخزين ملفات المعطيات عن طريق الاستعلام SELECT file_name FROM dba_data_files، ثم نستخدم نفس المسار في تعليمة CREATE TABLESPACE. وزّعنا الحجم 1000MB على ثلاثة ملفات (334 + 333 + 333)، مع تفعيل AUTOEXTEND بزيادة 10MB، والحد الأقصى الكلي 2000MB موزعاً (667 + 667 + 666). أخيراً نتحقق من النتيجة عبر dba_data_files.

### 2. فحص ملفات التحكم قبل فتح قاعدة البيانات (MOUNT Mode)

**التعليمة (SQL /Command):**

```sql
SHUTDOWN IMMEDIATE;
STARTUP MOUNT;
SELECT status FROM v$instance;
SELECT name,status  FROM v$controlfile;
ALTER DATABASE OPEN;
```

**التوضيح:**

نغلق قاعدة البياناتثم نشغلها حتى مرحلة الـMount، ونتأكدأن حالة الـinstance هيMOUNTED. في هذه المرحلة تكون ملفات التحكم مقروءة لكن قاعدة البيانات غير مفتوحة للمستخدمين، فنعرض ملفات التحكم منv$controlfile ثم نفتح القاعدة بـALTER DATABASE OPEN.

**الخرج:**

```text
STATUS
------------
MOUNTED

NAME                                               STATUS
-------------------------------------------------- -------
C:\ORACLEXE\APP\ORACLE\ORADATA\XE\CONTROL.DBF
```

ملاحظة:[شرح مختصر عند الحاجة]

### 3. عرض الحجم الفعلي المخصص لمكونات الذاكرة

**التعليمة (SQL / Command):**

```sql
SELECT component, ROUND(current_size / 1024 / 1024, 2) AS current_mb FROM v$memory_dynamic_components WHERE current_size > 0;
```

**الخرج  (Output)**

```text
COMPONENT                      CURRENT_MB
------------------------------ ----------
shared pool                           208
large pool                             12
java pool                               4
SGA Target                            612
DEFAULT buffer cache                  284
Shared IO Pool                         92
PGA Target                            412
```

### 4. إنشاء مساحة تخزين مؤقتة افتراضية (Temporary Tablespace)

**التعليمة (SQL / Command):**

```sql
CREATE TEMPORARY TABLESPACE homework_temp
TEMPFILE 'C:\oraclexe\app\oracle\oradata\XE\homework_temp01.dbf'
SIZE 200M;

ALTER DATABASE DEFAULT TEMPORARY TABLESPACE homework_temp;

SELECT tablespace_name, file_name, bytes/1024/1024 AS size_mb
FROM dba_temp_files
WHERE tablespace_name = 'HOMEWORK_TEMP';
```

**الخرج / (Output):**

```text
HOMEWORK_TEMP        C:\ORACLEXE\APP\ORACLE\ORADATA\XE\HOMEWORK_TEMP01.DBF          200
```

ملاحظة:[شرح مختصر عند الحاجة]

### 5. إنشاء ملف التعريف (Profile:homeworkpf)

**التعليمة (SQL / Command):**

```sql
-- Required to enforce IDLE_TIME and SESSIONS_PER_USER (default is FALSE)
ALTER SYSTEM SET RESOURCE_LIMIT = TRUE SCOPE = BOTH;

CREATE PROFILE homeworkpf LIMIT
    PASSWORD_LIFE_TIME 30
    FAILED_LOGIN_ATTEMPTS 3
    PASSWORD_LOCK_TIME 1
    IDLE_TIME 15
    SESSIONS_PER_USER 2;

-- PASSWORD_LOCK_TIME is in days, IDLE_TIME is in minutes
SELECT resource_name, limit
FROM dba_profiles
WHERE profile = 'HOMEWORKPF'
AND resource_name IN ('PASSWORD_LIFE_TIME','FAILED_LOGIN_ATTEMPTS',
    'PASSWORD_LOCK_TIME','IDLE_TIME','SESSIONS_PER_USER');


```

### 6. إنشاء المستخدم (homeworku) ومنح الصلاحيات الأساسية

**التعليمة (SQL / Command):**

```sql
CREATE USER homeworku
IDENTIFIED BY homework123
DEFAULT TABLESPACE homeworkts
QUOTA 100M ON homeworkts
PROFILE homeworkpf;

GRANT CREATE SESSION, CREATE TABLE TO homeworku;
```

### 7. إنشاء دور (Role) وإسناده مع استعلامات اختبارية

**التعليمة (SQL /Command):**

```sql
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
```

**التوضيح:**

أولاً ننشئ جدولاً تجريبياًtest_table ضمن حساب آخر موجود في النظام وهوSYSTEM

ثانياً نضع الصلاحيات في الـrole (الاتصال، إنشاء الفهارس، القراءة و DML على الجدول)

أخيراً نسند الدور للمستخدم homeworku، ثم نتصل به وننفذ استعلامات اختبارية تثبت أن كل صلاحية ممنوحة تعمل، وأن العملية غير الممنوحة (DROP) تُرفض.

ملاحظة:[شرح مختصر عند الحاجة]

### 8. إجبار الانتقال بين ملفاتRedo Log وفحص حالتها

**التعليمة (SQL / Command):**

```sql
ALTER SYSTEM SWITCH LOGFILE;
COLUMN member FORMAT A55
COLUMN status FORMAT A12

SELECT l.group#,
       lf.member,
       l.status,
       l.bytes / 1024 / 1024 AS size_mb
FROM v$log l
JOIN v$logfile lf ON l.group# = lf.group#
ORDER BY l.group#;
```

**الخرج / لقطة الشاشة (Output):**

```text
GROUP# MEMBER                                                  STATUSSIZE_MB
---------- ------------------------------------------------------- ------------ ----------
         1 C:\ORACLEXE\APP\ORACLE\FAST_RECOVERY_AREA\XE\ONLINELOG\ CURRENT              50
           O1_MF_1_OFN1FJDH_.LOG

         2 C:\ORACLEXE\APP\ORACLE\FAST_RECOVERY_AREA\XE\ONLINELOG\ ACTIVE               50
           O1_MF_2_OFN1FJGH_.LOG
```

### 9. أخذ نسخة احتياطية لكامل عناصر الحساب homeworku

ملاحظة:[يُضاف لاحقاً بعد اكتمال بناء الجداول والإجرائيات]

### 10. بناء بنية المعطيات ضمن الـ Schema الخاصة بالمستخدم homeworku

**التوضيح:**

نتصل بالمستخدم homeworku (sqlplus homeworku/homework123) وننفذ تعليمات الإنشاء، فتصبح الجداول ملكاً له ضمن الـ Schema الخاص به، وتُخزَّن في المساحة الافتراضية homeworkts. يكفي لذلك صلاحية CREATE TABLE الممنوحة في النقطة 6.

تحويل المخطط: كل علاقة One-to-Many تتحول إلى مفتاح أجنبي في جدول الطرف المتعدد، والعلاقة Many-to-Many بين Customer و Account تتحول إلى الجدول الوسيط Customer_Account بمفتاح أساسي مركب (Customer_ID, Account_ID).

الطرف الإجباري (Mandatory) يتحول إلى NOT NULL، والاختياري (Optional) يبقى قابلاً لـ NULL، مثل Receiver_Account_ID و ECustomer_ID و Card_ID و Employee_ID في جدول الحركات، و Late_Fee في دفعات القروض.

ترتيب الإنشاء حسب الاعتمادية: الجداول الأب أولاً (Branch, Customer, External_Customer)، ثم (Employee, Account, Loan)، ثم Customer_Account، ثم (Card, Loan_Payment)، وأخيراً Transactions.

قيود CHECK تحدد القيم المسموحة للأنواع والحالات (مثل Transaction_Type: WITHDRAWAL / TRANSFER / DEPOSIT)، وتمنع المبالغ غير الموجبة والرصيد السالب.

مفتاحان أجنبيان مركبان من Card و Loan_Payment إلى Customer_Account يضمنان أن صاحب البطاقة أو الدفعة هو أحد مالكي الحساب المرتبط بها.

القيد chk_trx_parties يفرض أن الإيداع والسحب بلا طرف مقابل، وأن التحويل يكون إما إلى حساب داخلي أو إلى عميل خارجي، والقيد chk_trx_diff_acc يمنع التحويل من الحساب إلى نفسه.

سُمّي جدول Transaction باسم Transactions لتجنب الالتباس مع مفهوم المعاملة (Transaction) في SQL و PL/SQL.

لا يدعم Oracle 11g الأعمدة من نوع IDENTITY، لذلك تُدخل قيم المفاتيح الأساسية يدوياً.

لم نُنشئ أي فهارس إضافية، فقط الفهارس التي ينشئها Oracle تلقائياً للمفاتيح الأساسية وقيود UNIQUE، لأن النقطتين 9 و 10 من القسم الثاني تتطلبان مقارنة خطة التنفيذ قبل الفهارس وبعدها.

**التعليمة (SQL / Command):**

```sql
-- Level 1: tables that depend on nothing
CREATE TABLE Branch (
    Branch_ID     NUMBER(10)     CONSTRAINT pk_branch PRIMARY KEY,
    Branch_Code   VARCHAR2(10)   NOT NULL,
    Address       VARCHAR2(200)  NOT NULL,
    Phone         VARCHAR2(20),
    CONSTRAINT uq_branch_code UNIQUE (Branch_Code)
);

CREATE TABLE Customer (
    Customer_ID    NUMBER(10)     CONSTRAINT pk_customer PRIMARY KEY,
    First_Name     VARCHAR2(50)   NOT NULL,
    Last_Name      VARCHAR2(50)   NOT NULL,
    Date_of_Birth  DATE           NOT NULL,
    Address        VARCHAR2(200),
    Phone          VARCHAR2(20),
    Email          VARCHAR2(100),
    CONSTRAINT uq_customer_email UNIQUE (Email)
);

CREATE TABLE External_Customer (
    ECustomer_ID    NUMBER(10)     CONSTRAINT pk_external_customer PRIMARY KEY,
    First_Name      VARCHAR2(50)   NOT NULL,
    Last_Name       VARCHAR2(50)   NOT NULL,
    Bank_Name       VARCHAR2(100)  NOT NULL,
    IBAN_Number     VARCHAR2(34)   NOT NULL,
    Account_Number  VARCHAR2(30),
    CONSTRAINT uq_ext_customer_iban UNIQUE (IBAN_Number)
);

-- Level 2
CREATE TABLE Employee (
    Employee_ID  NUMBER(10)    CONSTRAINT pk_employee PRIMARY KEY,
    First_Name   VARCHAR2(50)  NOT NULL,
    Last_Name    VARCHAR2(50)  NOT NULL,
    Position     VARCHAR2(20)  NOT NULL,
    Branch_ID    NUMBER(10)    NOT NULL,
    CONSTRAINT chk_employee_position
        CHECK (Position IN ('MANAGER', 'TELLER', 'LOAN_OFFICER', 'CLERK')),
    CONSTRAINT fk_employee_branch
        FOREIGN KEY (Branch_ID) REFERENCES Branch (Branch_ID)
);

CREATE TABLE Account (
    Account_ID      NUMBER(10)     CONSTRAINT pk_account PRIMARY KEY,
    Account_Number  VARCHAR2(20)   NOT NULL,
    Account_Type    VARCHAR2(10)   NOT NULL,
    Balance         NUMBER(15,2)   DEFAULT 0 NOT NULL,
    Opening_Date    DATE           DEFAULT SYSDATE NOT NULL,
    Branch_ID       NUMBER(10)     NOT NULL,
    CONSTRAINT uq_account_number  UNIQUE (Account_Number),
    CONSTRAINT chk_account_type   CHECK (Account_Type IN ('SAVINGS', 'CURRENT')),
    CONSTRAINT chk_account_balance CHECK (Balance >= 0),
    CONSTRAINT fk_account_branch
        FOREIGN KEY (Branch_ID) REFERENCES Branch (Branch_ID)
);

CREATE TABLE Loan (
    Loan_ID           NUMBER(10)    CONSTRAINT pk_loan PRIMARY KEY,
    Loan_Amount       NUMBER(15,2)  NOT NULL,
    Interest_Rate     NUMBER(5,2)   NOT NULL,
    Term              NUMBER(3)     NOT NULL,
    Application_Date  DATE          DEFAULT SYSDATE NOT NULL,
    Approval_Status   VARCHAR2(10)  DEFAULT 'PENDING' NOT NULL,
    Customer_ID       NUMBER(10)    NOT NULL,
    CONSTRAINT chk_loan_amount CHECK (Loan_Amount > 0),
    CONSTRAINT chk_loan_rate   CHECK (Interest_Rate >= 0),
    CONSTRAINT chk_loan_term   CHECK (Term > 0),
    CONSTRAINT chk_loan_status
        CHECK (Approval_Status IN ('PENDING', 'APPROVED', 'REJECTED')),
    CONSTRAINT fk_loan_customer
        FOREIGN KEY (Customer_ID) REFERENCES Customer (Customer_ID)
);

-- Level 3: M:N bridge between Customer and Account
CREATE TABLE Customer_Account (
    Customer_ID      NUMBER(10)   NOT NULL,
    Account_ID       NUMBER(10)   NOT NULL,
    Ownership_Share  NUMBER(5,2)  NOT NULL,
    CONSTRAINT pk_customer_account PRIMARY KEY (Customer_ID, Account_ID),
    CONSTRAINT chk_cust_acc_share
        CHECK (Ownership_Share > 0 AND Ownership_Share <= 100),
    CONSTRAINT fk_cust_acc_customer
        FOREIGN KEY (Customer_ID) REFERENCES Customer (Customer_ID),
    CONSTRAINT fk_cust_acc_account
        FOREIGN KEY (Account_ID) REFERENCES Account (Account_ID)
);

-- Level 4
CREATE TABLE Card (
    Card_ID          NUMBER(10)    CONSTRAINT pk_card PRIMARY KEY,
    Card_Number      VARCHAR2(16)  NOT NULL,
    Card_Type        VARCHAR2(10)  NOT NULL,
    Expiration_Date  DATE          NOT NULL,
    CVV_Code         VARCHAR2(3)   NOT NULL,
    Issue_Date       DATE          NOT NULL,
    Card_Status      VARCHAR2(10)  NOT NULL,
    Account_ID       NUMBER(10)    NOT NULL,
    Customer_ID      NUMBER(10)    NOT NULL,
    CONSTRAINT uq_card_number  UNIQUE (Card_Number),
    CONSTRAINT chk_card_type   CHECK (Card_Type IN ('DEBIT', 'CREDIT')),
    CONSTRAINT chk_card_status CHECK (Card_Status IN ('ACTIVE', 'BLOCKED', 'EXPIRED')),
    CONSTRAINT chk_card_dates  CHECK (Expiration_Date > Issue_Date),
    CONSTRAINT fk_card_account
        FOREIGN KEY (Account_ID) REFERENCES Account (Account_ID),
    CONSTRAINT fk_card_customer
        FOREIGN KEY (Customer_ID) REFERENCES Customer (Customer_ID),
    -- the card holder must be one of the owners of the card's account
    CONSTRAINT fk_card_cust_acc
        FOREIGN KEY (Customer_ID, Account_ID)
        REFERENCES Customer_Account (Customer_ID, Account_ID)
);

CREATE TABLE Loan_Payment (
    Payment_ID            NUMBER(10)    CONSTRAINT pk_loan_payment PRIMARY KEY,
    Loan_ID               NUMBER(10)    NOT NULL,
    Customer_ID           NUMBER(10)    NOT NULL,
    Account_ID            NUMBER(10)    NOT NULL,
    Payment_Date          DATE          DEFAULT SYSDATE NOT NULL,
    Payment_Amount        NUMBER(15,2)  NOT NULL,
    Remaining_Balance     NUMBER(15,2)  NOT NULL,
    Payment_Status        VARCHAR2(10)  NOT NULL,
    Late_Fee              NUMBER(10,2),
    Account_Cut_Off_Date  DATE          NOT NULL,
    CONSTRAINT chk_lp_amount    CHECK (Payment_Amount > 0),
    CONSTRAINT chk_lp_remaining CHECK (Remaining_Balance >= 0),
    CONSTRAINT chk_lp_status    CHECK (Payment_Status IN ('ON_TIME', 'LATE')),
    CONSTRAINT chk_lp_late_fee  CHECK (Late_Fee >= 0),
    CONSTRAINT fk_lp_loan
        FOREIGN KEY (Loan_ID) REFERENCES Loan (Loan_ID),
    CONSTRAINT fk_lp_customer
        FOREIGN KEY (Customer_ID) REFERENCES Customer (Customer_ID),
    CONSTRAINT fk_lp_account
        FOREIGN KEY (Account_ID) REFERENCES Account (Account_ID),
    -- the payment must come from an account owned by the paying customer
    CONSTRAINT fk_lp_cust_acc
        FOREIGN KEY (Customer_ID, Account_ID)
        REFERENCES Customer_Account (Customer_ID, Account_ID)
);

-- Level 5
CREATE TABLE Transactions (
    Transaction_ID       NUMBER(10)     CONSTRAINT pk_transactions PRIMARY KEY,
    Transaction_Date     DATE           DEFAULT SYSDATE NOT NULL,
    Transaction_Type     VARCHAR2(10)   NOT NULL,
    Amount               NUMBER(15,2)   NOT NULL,
    Description          VARCHAR2(200),
    Sender_Account_ID    NUMBER(10)     NOT NULL,
    Receiver_Account_ID  NUMBER(10),
    ECustomer_ID         NUMBER(10),
    Card_ID              NUMBER(10),
    Employee_ID          NUMBER(10),
    CONSTRAINT chk_trx_type
        CHECK (Transaction_Type IN ('WITHDRAWAL', 'TRANSFER', 'DEPOSIT')),
    CONSTRAINT chk_trx_amount CHECK (Amount > 0),
    -- DEPOSIT / WITHDRAWAL: no counter-party
    -- TRANSFER: exactly one of (internal receiver, external customer)
    CONSTRAINT chk_trx_parties CHECK (
        (Transaction_Type IN ('DEPOSIT', 'WITHDRAWAL')
            AND Receiver_Account_ID IS NULL AND ECustomer_ID IS NULL)
        OR
        (Transaction_Type = 'TRANSFER'
            AND (   (Receiver_Account_ID IS NOT NULL AND ECustomer_ID IS NULL)
                 OR (Receiver_Account_ID IS NULL AND ECustomer_ID IS NOT NULL)))
    ),
    CONSTRAINT chk_trx_diff_acc CHECK (Receiver_Account_ID <> Sender_Account_ID),
    CONSTRAINT fk_trx_sender
        FOREIGN KEY (Sender_Account_ID) REFERENCES Account (Account_ID),
    CONSTRAINT fk_trx_receiver
        FOREIGN KEY (Receiver_Account_ID) REFERENCES Account (Account_ID),
    CONSTRAINT fk_trx_ecustomer
        FOREIGN KEY (ECustomer_ID) REFERENCES External_Customer (ECustomer_ID),
    CONSTRAINT fk_trx_card
        FOREIGN KEY (Card_ID) REFERENCES Card (Card_ID),
    CONSTRAINT fk_trx_employee
        FOREIGN KEY (Employee_ID) REFERENCES Employee (Employee_ID)
);
```

**التحقق (SQL):**

```sql
SELECT table_name, tablespace_name FROM user_tables ORDER BY table_name;

SELECT table_name,
       SUM(CASE constraint_type WHEN 'P' THEN 1 ELSE 0 END) AS pk,
       SUM(CASE constraint_type WHEN 'U' THEN 1 ELSE 0 END) AS uq,
       SUM(CASE constraint_type WHEN 'R' THEN 1 ELSE 0 END) AS fk,
       SUM(CASE WHEN constraint_type = 'C'
                 AND constraint_name NOT LIKE 'SYS\_%' ESCAPE '\' THEN 1 ELSE 0 END) AS chk
FROM user_constraints
GROUP BY table_name ORDER BY table_name;

SELECT c.table_name, c.constraint_name, p.table_name AS parent_table
FROM user_constraints c
JOIN user_constraints p ON c.r_constraint_name = p.constraint_name
WHERE c.constraint_type = 'R'
ORDER BY c.table_name, c.constraint_name;
```

**الخرج (Output):**

```text
TABLE_NAME         TABLESPACE_NAME
------------------ ---------------
ACCOUNT            HOMEWORKTS
BRANCH             HOMEWORKTS
CARD               HOMEWORKTS
CUSTOMER           HOMEWORKTS
CUSTOMER_ACCOUNT   HOMEWORKTS
EMPLOYEE           HOMEWORKTS
EXTERNAL_CUSTOMER  HOMEWORKTS
LOAN               HOMEWORKTS
LOAN_PAYMENT       HOMEWORKTS
TRANSACTIONS       HOMEWORKTS

TABLE_NAME                 PK         UQ         FK        CHK
------------------ ---------- ---------- ---------- ----------
ACCOUNT                     1          1          1          2
BRANCH                      1          1          0          0
CARD                        1          1          3          3
CUSTOMER                    1          1          0          0
CUSTOMER_ACCOUNT            1          0          2          1
EMPLOYEE                    1          0          1          1
EXTERNAL_CUSTOMER           1          1          0          0
LOAN                        1          0          1          4
LOAN_PAYMENT                1          0          4          4
TRANSACTIONS                1          0          5          4

TABLE_NAME         CONSTRAINT_NAME      PARENT_TABLE
------------------ -------------------- ------------------
ACCOUNT            FK_ACCOUNT_BRANCH    BRANCH
CARD               FK_CARD_ACCOUNT      ACCOUNT
CARD               FK_CARD_CUSTOMER     CUSTOMER
CARD               FK_CARD_CUST_ACC     CUSTOMER_ACCOUNT
CUSTOMER_ACCOUNT   FK_CUST_ACC_ACCOUNT  ACCOUNT
CUSTOMER_ACCOUNT   FK_CUST_ACC_CUSTOMER CUSTOMER
EMPLOYEE           FK_EMPLOYEE_BRANCH   BRANCH
LOAN               FK_LOAN_CUSTOMER     CUSTOMER
LOAN_PAYMENT       FK_LP_ACCOUNT        ACCOUNT
LOAN_PAYMENT       FK_LP_CUSTOMER       CUSTOMER
LOAN_PAYMENT       FK_LP_CUST_ACC       CUSTOMER_ACCOUNT
LOAN_PAYMENT       FK_LP_LOAN           LOAN
TRANSACTIONS       FK_TRX_CARD          CARD
TRANSACTIONS       FK_TRX_ECUSTOMER     EXTERNAL_CUSTOMER
TRANSACTIONS       FK_TRX_EMPLOYEE      EMPLOYEE
TRANSACTIONS       FK_TRX_RECEIVER      ACCOUNT
TRANSACTIONS       FK_TRX_SENDER        ACCOUNT
```

### 10.1. ملء الجداول ببيانات تجريبية (Seed)

**التوضيح:**

البيانات مصممة لتغطي الحالات التي تحتاجها إجرائيات القسم الثاني:

- حسابات مشتركة بنسب ملكية مختلفة (60% مع 40%، و 50% مع 50%، و 70% مع 30%) وعملاء يملكون أكثر من حساب، لاختبار دالة صافي الرصيد.

- الحسابان 101 و 102 بأرصدة كافية لعمليتي التحويل المتزامنتين في النقطة 11.

- بطاقة موقوفة (BLOCKED) وبطاقة منتهية (EXPIRED) إلى جانب البطاقات الفعالة، للتحقق من صلاحية البطاقة.

- قروض بالحالات الثلاث (APPROVED / PENDING / REJECTED)، ودفعات منتظمة وأخرى متأخرة بغرامات تأخير، لتقرير القروض المتأخرة.

- حركات من الأنواع الثلاثة، منها تحويلات لعملاء خارجيين وعمليات صراف آلي دون موظف.

قيم المفاتيح أصغر من 1000، وأي Sequence يُنشأ لاحقاً يبدأ من 1000. نسبة الملكية نسبة مئوية مجموعها 100 لكل حساب. الرصيد في جدول Account هو الرصيد الحالي، والحركات أمثلة تاريخية وليست سجلاً كاملاً له.

Remaining_Balance لكل دفعة = قيمة القرض - مجموع الدفعات حتى هذه الدفعة. الدفعة متأخرة (LATE) عندما يكون Payment_Date بعد Account_Cut_Off_Date، وعندها تكون Late_Fee أكبر من الصفر.

**التعليمة (SQL / Command):**

```sql
-- Branch  (branch 3 has no accounts and no employees: allowed by the ERD)
INSERT INTO Branch VALUES (1, 'DAM-01', 'Damascus - Mazzeh Highway', '011-6110001');
INSERT INTO Branch VALUES (2, 'ALP-01', 'Aleppo - Al Aziziyah', '021-2110002');
INSERT INTO Branch VALUES (3, 'HMS-01', 'Homs - Al Hamra Street', '031-2110003');

-- Customer
INSERT INTO Customer VALUES (1, 'Ahmad', 'Haddad', DATE '1985-04-12', 'Damascus - Mazzeh', '0933000001', 'ahmad.haddad@mail.com');
INSERT INTO Customer VALUES (2, 'Lina', 'Khoury', DATE '1990-09-03', 'Damascus - Malki', '0933000002', 'lina.khoury@mail.com');
INSERT INTO Customer VALUES (3, 'Omar', 'Saleh', DATE '1978-01-25', 'Damascus - Abu Rummaneh', '0933000003', 'omar.saleh@mail.com');
INSERT INTO Customer VALUES (4, 'Rana', 'Saleh', DATE '1982-06-30', 'Damascus - Abu Rummaneh', '0933000004', 'rana.saleh@mail.com');
INSERT INTO Customer VALUES (5, 'Khaled', 'Ibrahim', DATE '1975-11-17', 'Aleppo - Al Jamiliyah', '0944000005', 'khaled.ibrahim@mail.com');
INSERT INTO Customer VALUES (6, 'Maya', 'Ibrahim', DATE '1988-02-08', 'Aleppo - Al Jamiliyah', '0944000006', 'maya.ibrahim@mail.com');
INSERT INTO Customer VALUES (7, 'Samer', 'Nasser', DATE '1993-07-21', 'Aleppo - Al Shahba', '0944000007', 'samer.nasser@mail.com');
INSERT INTO Customer VALUES (8, 'Huda', 'Mansour', DATE '2000-12-05', 'Damascus - Kafr Souseh', '0933000008', 'huda.mansour@mail.com');

-- External_Customer  (customer 3 has no transactions: allowed)
INSERT INTO External_Customer VALUES (1, 'Fadi', 'Azar', 'Commercial Bank of Syria', 'SY21CBS00000000000000001234', '000001234');
INSERT INTO External_Customer VALUES (2, 'Nour', 'Hamdan', 'Bank Audi Syria', 'SY45BAS00000000000000005678', '000005678');
INSERT INTO External_Customer VALUES (3, 'Tarek', 'Yousef', 'Byblos Bank Syria', 'SY67BBS00000000000000009012', '000009012');

-- Employee
INSERT INTO Employee VALUES (1, 'Rami', 'Darwish', 'MANAGER', 1);
INSERT INTO Employee VALUES (2, 'Dana', 'Haddad', 'TELLER', 1);
INSERT INTO Employee VALUES (3, 'Yazan', 'Kassem', 'TELLER', 1);
INSERT INTO Employee VALUES (4, 'Salma', 'Rahal', 'LOAN_OFFICER', 1);
INSERT INTO Employee VALUES (5, 'Majd', 'Sabbagh', 'MANAGER', 2);
INSERT INTO Employee VALUES (6, 'Hiba', 'Najjar', 'TELLER', 2);
INSERT INTO Employee VALUES (7, 'George', 'Atallah', 'CLERK', 2);

-- Account  (101, 102 = accounts of Section 2 point 11)
INSERT INTO Account VALUES (101, 'ACC-0000101', 'CURRENT', 12500.00, DATE '2024-03-10', 1);
INSERT INTO Account VALUES (102, 'ACC-0000102', 'CURRENT', 4800.00, DATE '2024-05-22', 1);
INSERT INTO Account VALUES (103, 'ACC-0000103', 'SAVINGS', 18250.00, DATE '2023-11-02', 1);
INSERT INTO Account VALUES (104, 'ACC-0000104', 'CURRENT', 21000.00, DATE '2024-01-15', 1);
INSERT INTO Account VALUES (105, 'ACC-0000105', 'SAVINGS', 9600.00, DATE '2023-06-18', 1);
INSERT INTO Account VALUES (106, 'ACC-0000106', 'CURRENT', 13450.00, DATE '2024-08-01', 1);
INSERT INTO Account VALUES (107, 'ACC-0000107', 'CURRENT', 6100.00, DATE '2024-02-27', 2);
INSERT INTO Account VALUES (108, 'ACC-0000108', 'SAVINGS', 147500.00, DATE '2022-09-09', 2);
INSERT INTO Account VALUES (109, 'ACC-0000109', 'SAVINGS', 500.00, DATE '2026-10-01', 2);
INSERT INTO Account VALUES (110, 'ACC-0000110', 'CURRENT', 9500.00, DATE '2025-04-04', 2);

-- Customer_Account  (shares are % and add up to 100 per account)
--   103 shared 60/40 (Omar/Rana), 105 shared 50/50 (Khaled/Maya),
--   110 shared 70/30 (Ahmad/Samer); Omar, Khaled, Ahmad own 2 accounts
INSERT INTO Customer_Account VALUES (1, 101, 100);
INSERT INTO Customer_Account VALUES (2, 102, 100);
INSERT INTO Customer_Account VALUES (3, 103, 60);
INSERT INTO Customer_Account VALUES (4, 103, 40);
INSERT INTO Customer_Account VALUES (3, 104, 100);
INSERT INTO Customer_Account VALUES (5, 105, 50);
INSERT INTO Customer_Account VALUES (6, 105, 50);
INSERT INTO Customer_Account VALUES (5, 106, 100);
INSERT INTO Customer_Account VALUES (6, 107, 100);
INSERT INTO Customer_Account VALUES (7, 108, 100);
INSERT INTO Customer_Account VALUES (8, 109, 100);
INSERT INTO Customer_Account VALUES (1, 110, 70);
INSERT INTO Customer_Account VALUES (7, 110, 30);

-- Card  (columns: id, number, type, expiry, cvv, issue, status, account, customer)
--   card 4 = BLOCKED, card 5 = EXPIRED  (for Section 2 point 3)
INSERT INTO Card VALUES (1, '4000123400000001', 'DEBIT', DATE '2029-05-31', '123', DATE '2025-05-01', 'ACTIVE', 101, 1);
INSERT INTO Card VALUES (2, '4000123400000002', 'DEBIT', DATE '2029-08-31', '456', DATE '2025-08-15', 'ACTIVE', 102, 2);
INSERT INTO Card VALUES (3, '5100123400000003', 'CREDIT', DATE '2028-11-30', '789', DATE '2024-11-20', 'ACTIVE', 103, 3);
INSERT INTO Card VALUES (4, '4000123400000004', 'DEBIT', DATE '2028-11-30', '045', DATE '2024-11-20', 'BLOCKED', 103, 4);
INSERT INTO Card VALUES (5, '4000123400000005', 'DEBIT', DATE '2026-03-31', '321', DATE '2023-03-01', 'EXPIRED', 105, 5);
INSERT INTO Card VALUES (6, '5100123400000006', 'CREDIT', DATE '2029-02-28', '654', DATE '2025-02-10', 'ACTIVE', 107, 6);
INSERT INTO Card VALUES (7, '4000123400000007', 'DEBIT', DATE '2030-01-31', '987', DATE '2026-01-05', 'ACTIVE', 108, 7);
INSERT INTO Card VALUES (8, '4000123400000008', 'DEBIT', DATE '2030-04-30', '012', DATE '2025-04-10', 'ACTIVE', 110, 1);

-- Loan  (columns: id, amount, rate %, term months, application date, status, customer)
--   Lina (2) and Rana (4) have no loans; loan 5 PENDING, loan 6 REJECTED
INSERT INTO Loan VALUES (1, 50000, 7.50, 60, DATE '2025-01-10', 'APPROVED', 1);
INSERT INTO Loan VALUES (2, 20000, 6.00, 24, DATE '2025-03-01', 'APPROVED', 3);
INSERT INTO Loan VALUES (3, 30000, 8.00, 36, DATE '2025-02-15', 'APPROVED', 5);
INSERT INTO Loan VALUES (4, 10000, 5.50, 12, DATE '2025-06-01', 'APPROVED', 6);
INSERT INTO Loan VALUES (5, 15000, 9.00, 24, DATE '2026-11-20', 'PENDING', 7);
INSERT INTO Loan VALUES (6, 8000, 7.00, 12, DATE '2026-10-05', 'REJECTED', 8);

-- Loan_Payment
-- columns: id, loan, customer, account, payment date, amount,
--          remaining, status, late fee, cut-off (due) date
-- LATE  <=> payment date > cut-off date, and then Late_Fee > 0
-- ON_TIME rows use Late_Fee NULL or 0 (both cases exist on purpose)
-- Late summary (Section 2 point 10): loan 3 = 3 late / 200,
--                                    loan 1 = 2 late / 125, loan 2 = 1 late / 25
-- Loan 1: Ahmad (1), installment 2000, paid from 101 or 110
INSERT INTO Loan_Payment VALUES (1, 1, 1, 101, DATE '2026-02-08', 2000, 48000, 'ON_TIME', NULL, DATE '2026-02-10');
INSERT INTO Loan_Payment VALUES (2, 1, 1, 101, DATE '2026-03-15', 2000, 46000, 'LATE', 50, DATE '2026-03-10');
INSERT INTO Loan_Payment VALUES (3, 1, 1, 110, DATE '2026-04-09', 2000, 44000, 'ON_TIME', 0, DATE '2026-04-10');
INSERT INTO Loan_Payment VALUES (4, 1, 1, 101, DATE '2026-05-20', 2000, 42000, 'LATE', 75, DATE '2026-05-10');
-- Loan 2: Omar (3), installment 1000, paid from 103 or 104
INSERT INTO Loan_Payment VALUES (5, 2, 3, 104, DATE '2026-01-01', 1000, 19000, 'ON_TIME', NULL, DATE '2026-01-01');
INSERT INTO Loan_Payment VALUES (6, 2, 3, 104, DATE '2026-02-01', 1000, 18000, 'ON_TIME', NULL, DATE '2026-02-01');
INSERT INTO Loan_Payment VALUES (7, 2, 3, 103, DATE '2026-03-05', 1000, 17000, 'LATE', 25, DATE '2026-03-01');
-- Loan 3: Khaled (5), installment 1000, paid from 105 or 106
INSERT INTO Loan_Payment VALUES (8, 3, 5, 106, DATE '2026-01-20', 1000, 29000, 'LATE', 40, DATE '2026-01-15');
INSERT INTO Loan_Payment VALUES (9, 3, 5, 106, DATE '2026-02-25', 1000, 28000, 'LATE', 60, DATE '2026-02-15');
INSERT INTO Loan_Payment VALUES (10, 3, 5, 105, DATE '2026-03-14', 1000, 27000, 'ON_TIME', NULL, DATE '2026-03-15');
INSERT INTO Loan_Payment VALUES (11, 3, 5, 106, DATE '2026-04-30', 1000, 26000, 'LATE', 100, DATE '2026-04-15');
-- Loan 4: Maya (6), installment 2500, paid from 107
INSERT INTO Loan_Payment VALUES (12, 4, 6, 107, DATE '2026-07-01', 2500, 7500, 'ON_TIME', NULL, DATE '2026-07-01');
INSERT INTO Loan_Payment VALUES (13, 4, 6, 107, DATE '2026-08-01', 2500, 5000, 'ON_TIME', 0, DATE '2026-08-01');

-- Transactions
-- columns: id, date, type, amount, description,
--          sender, receiver, external customer, card, employee
-- every account 101..110 appears at least once (ERD: mandatory)
-- employee NULL = ATM / online;  card NULL = no card used
-- opening / cash deposits at the counter
INSERT INTO Transactions VALUES (1, TO_DATE('2026-01-05 09:15','YYYY-MM-DD HH24:MI'), 'DEPOSIT', 5000, 'Cash deposit', 101, NULL, NULL, NULL, 2);
INSERT INTO Transactions VALUES (2, TO_DATE('2026-01-06 10:02','YYYY-MM-DD HH24:MI'), 'DEPOSIT', 3000, 'Cash deposit', 102, NULL, NULL, NULL, 2);
INSERT INTO Transactions VALUES (3, TO_DATE('2026-01-07 11:40','YYYY-MM-DD HH24:MI'), 'DEPOSIT', 20000, 'Savings deposit', 103, NULL, NULL, NULL, 3);
INSERT INTO Transactions VALUES (4, TO_DATE('2026-01-08 19:30','YYYY-MM-DD HH24:MI'), 'DEPOSIT', 8000, 'ATM cash deposit', 104, NULL, NULL, NULL, NULL);
INSERT INTO Transactions VALUES (5, TO_DATE('2026-01-10 09:05','YYYY-MM-DD HH24:MI'), 'DEPOSIT', 12000, 'Cash deposit', 105, NULL, NULL, NULL, 3);
INSERT INTO Transactions VALUES (6, TO_DATE('2026-01-12 12:20','YYYY-MM-DD HH24:MI'), 'DEPOSIT', 15000, 'Salary deposit', 106, NULL, NULL, NULL, 2);
INSERT INTO Transactions VALUES (7, TO_DATE('2026-01-14 10:45','YYYY-MM-DD HH24:MI'), 'DEPOSIT', 9000, 'Cash deposit', 107, NULL, NULL, NULL, 6);
INSERT INTO Transactions VALUES (8, TO_DATE('2026-01-15 13:00','YYYY-MM-DD HH24:MI'), 'DEPOSIT', 150000, 'Property sale deposit', 108, NULL, NULL, NULL, 5);
INSERT INTO Transactions VALUES (9, TO_DATE('2026-10-01 09:30','YYYY-MM-DD HH24:MI'), 'DEPOSIT', 500, 'Opening deposit', 109, NULL, NULL, NULL, 6);
INSERT INTO Transactions VALUES (10, TO_DATE('2026-01-20 11:10','YYYY-MM-DD HH24:MI'), 'DEPOSIT', 7000, 'Cash deposit', 110, NULL, NULL, NULL, 6);
-- card withdrawals (card belongs to the sender account)
INSERT INTO Transactions VALUES (11, TO_DATE('2026-02-03 20:15','YYYY-MM-DD HH24:MI'), 'WITHDRAWAL', 200, 'ATM withdrawal', 101, NULL, NULL, 1, NULL);
INSERT INTO Transactions VALUES (12, TO_DATE('2026-02-04 18:40','YYYY-MM-DD HH24:MI'), 'WITHDRAWAL', 1000, 'ATM withdrawal', 103, NULL, NULL, 3, NULL);
INSERT INTO Transactions VALUES (13, TO_DATE('2026-03-11 17:25','YYYY-MM-DD HH24:MI'), 'WITHDRAWAL', 400, 'ATM withdrawal', 107, NULL, NULL, 6, NULL);
-- internal transfers
INSERT INTO Transactions VALUES (14, TO_DATE('2026-02-10 08:50','YYYY-MM-DD HH24:MI'), 'TRANSFER', 500, 'Online transfer', 101, 102, NULL, NULL, NULL);
INSERT INTO Transactions VALUES (15, TO_DATE('2026-02-11 09:10','YYYY-MM-DD HH24:MI'), 'TRANSFER', 300, 'Online transfer', 102, 101, NULL, NULL, NULL);
INSERT INTO Transactions VALUES (16, TO_DATE('2026-03-01 10:00','YYYY-MM-DD HH24:MI'), 'TRANSFER', 2500, 'Transfer at branch', 108, 110, NULL, NULL, 5);
INSERT INTO Transactions VALUES (17, TO_DATE('2026-04-02 14:35','YYYY-MM-DD HH24:MI'), 'TRANSFER', 750, 'Online transfer', 106, 104, NULL, NULL, NULL);
-- transfers to external customers
INSERT INTO Transactions VALUES (18, TO_DATE('2026-03-05 11:20','YYYY-MM-DD HH24:MI'), 'TRANSFER', 1200, 'Transfer to other bank', 105, NULL, 1, NULL, 6);
INSERT INTO Transactions VALUES (19, TO_DATE('2026-05-18 12:05','YYYY-MM-DD HH24:MI'), 'TRANSFER', 3000, 'Transfer to other bank', 108, NULL, 2, NULL, 7);
-- a large deposit (> 10,000)
INSERT INTO Transactions VALUES (20, TO_DATE('2026-06-01 09:45','YYYY-MM-DD HH24:MI'), 'DEPOSIT', 11000, 'Bonus deposit', 104, NULL, NULL, NULL, 3);

COMMIT;
```

**التحقق من البيانات وقواعد العمل (SQL):**

```sql
SELECT 'BRANCH' AS table_name, COUNT(*) AS row_count FROM Branch
UNION ALL SELECT 'CUSTOMER',          COUNT(*) FROM Customer
UNION ALL SELECT 'EXTERNAL_CUSTOMER', COUNT(*) FROM External_Customer
UNION ALL SELECT 'EMPLOYEE',          COUNT(*) FROM Employee
UNION ALL SELECT 'ACCOUNT',           COUNT(*) FROM Account
UNION ALL SELECT 'CUSTOMER_ACCOUNT',  COUNT(*) FROM Customer_Account
UNION ALL SELECT 'CARD',              COUNT(*) FROM Card
UNION ALL SELECT 'LOAN',              COUNT(*) FROM Loan
UNION ALL SELECT 'LOAN_PAYMENT',      COUNT(*) FROM Loan_Payment
UNION ALL SELECT 'TRANSACTIONS',      COUNT(*) FROM Transactions;

-- business rules that constraints cannot enforce (all must be 0)
SELECT 'Accounts without an owner' AS rule_check, COUNT(*) AS violations
FROM Account a
WHERE NOT EXISTS (SELECT 1 FROM Customer_Account ca WHERE ca.Account_ID = a.Account_ID)
UNION ALL
SELECT 'Customers without an account', COUNT(*)
FROM Customer c
WHERE NOT EXISTS (SELECT 1 FROM Customer_Account ca WHERE ca.Customer_ID = c.Customer_ID)
UNION ALL
SELECT 'Accounts whose shares do not add up to 100', COUNT(*)
FROM (SELECT Account_ID FROM Customer_Account
      GROUP BY Account_ID HAVING SUM(Ownership_Share) <> 100)
UNION ALL
SELECT 'Accounts without any transaction', COUNT(*)
FROM Account a
WHERE NOT EXISTS (SELECT 1 FROM Transactions t
                  WHERE a.Account_ID IN (t.Sender_Account_ID, t.Receiver_Account_ID))
UNION ALL
SELECT 'Payments by a customer other than the borrower', COUNT(*)
FROM Loan_Payment lp JOIN Loan l ON l.Loan_ID = lp.Loan_ID
WHERE lp.Customer_ID <> l.Customer_ID
UNION ALL
SELECT 'Payments on loans that are not APPROVED', COUNT(*)
FROM Loan_Payment lp JOIN Loan l ON l.Loan_ID = lp.Loan_ID
WHERE l.Approval_Status <> 'APPROVED'
UNION ALL
SELECT 'Wrong Remaining_Balance', COUNT(*)
FROM (SELECT lp.Remaining_Balance,
             l.Loan_Amount - SUM(lp.Payment_Amount)
                 OVER (PARTITION BY lp.Loan_ID
                       ORDER BY lp.Payment_Date, lp.Payment_ID) AS expected
      FROM Loan_Payment lp JOIN Loan l ON l.Loan_ID = lp.Loan_ID)
WHERE Remaining_Balance <> expected
UNION ALL
SELECT 'Payment status not matching dates / late fee', COUNT(*)
FROM Loan_Payment
WHERE (Payment_Status = 'LATE'    AND (Payment_Date <= Account_Cut_Off_Date OR NVL(Late_Fee, 0) = 0))
   OR (Payment_Status = 'ON_TIME' AND (Payment_Date >  Account_Cut_Off_Date OR NVL(Late_Fee, 0) > 0))
UNION ALL
SELECT 'Expired cards not marked EXPIRED', COUNT(*)
FROM Card
WHERE Expiration_Date < TRUNC(SYSDATE) AND Card_Status <> 'EXPIRED'
UNION ALL
SELECT 'Card used on an account it does not belong to', COUNT(*)
FROM Transactions t JOIN Card c ON c.Card_ID = t.Card_ID
WHERE c.Account_ID <> t.Sender_Account_ID;
```

**الخرج (Output):**

```text
TABLE_NAME            ROW_COUNT
-------------------- ----------
BRANCH                        3
CUSTOMER                      8
EXTERNAL_CUSTOMER             3
EMPLOYEE                      7
ACCOUNT                      10
CUSTOMER_ACCOUNT             13
CARD                          8
LOAN                          6
LOAN_PAYMENT                 13
TRANSACTIONS                 20

RULE_CHECK                                       VIOLATIONS
------------------------------------------------ ----------
Accounts without an owner                                 0
Customers without an account                              0
Accounts whose shares do not add up to 100                0
Accounts without any transaction                          0
Payments by a customer other than the borrower            0
Payments on loans that are not APPROVED                   0
Wrong Remaining_Balance                                   0
Payment status not matching dates / late fee              0
Expired cards not marked EXPIRED                          0
Card used on an account it does not belong to             0
```

ملاحظة:القواعد التي يتم فحصها لا يمكن فرضها بقيود FK أو CHECK، لذلك نتحقق منها باستعلامات، ويجب أن تكون نتيجة كل منها صفراً.

## القسم الثاني: قواعد المعطيات الفعالة و PL/SQL والفهارس

### 8. الجداول والحقول الممكن بناء فهارس Bitmap عليها

**متى يناسب فهرس Bitmap؟**

يخزن فهرس Bitmap لكل قيمة متميزة في العمود سلسلة بتات فيها بت لكل سطر (1 إذا كان السطر يحمل القيمة و 0 إذا لم يكن)، ويكون مناسباً عندما:

1. يكون عدد القيم المتميزة قليلاً مقارنة بعدد الأسطر (Low Cardinality)، فيكون الفهرس صغيراً جداً.

2. تجمع الاستعلامات عدة شروط بـ AND / OR أو تحسب COUNT، فيدمج Oracle السلاسل بعمليات بتية (BITMAP AND / BITMAP OR) دون قراءة الجدول.

3. يُقرأ الجدول كثيراً ويُعدَّل قليلاً.

العيب الأساسي: المدخل الواحد في الفهرس يغطي مجموعة كبيرة من الأسطر، فعند إدخال سطر أو حذفه أو تعديل العمود المفهرس يُقفل المدخل كله، وتنتظر الجلسات الأخرى التي تعدل أسطراً في نفس المجال. في نظام OLTP كثير العمليات المتزامنة يسبب هذا انتظاراً طويلاً وقد يؤدي إلى Deadlock. أما تعديل عمود آخر في السطر (مثل Balance) فلا يمس فهرس Bitmap على عمود مختلف.

**الحقول المناسبة:**

- Account.Account_Type (قيمتان: SAVINGS / CURRENT): الحسابات تُفتح نادراً ولا يتغير نوعها، وتعديل Balance المتكرر لا يمس هذا الفهرس.

- Account.Branch_ID (عدد الفروع قليل): مفتاح أجنبي بقيم قليلة جداً، مفيد لتقارير الحسابات حسب الفرع ولدمجه مع Account_Type.

- Card.Card_Type (قيمتان: DEBIT / CREDIT): البطاقات تُضاف نادراً.

- Card.Card_Status (ثلاث قيم: ACTIVE / BLOCKED / EXPIRED): الحالة تتغير نادراً، واستعلام مثل «البطاقات الفعالة من نوع DEBIT» يدمج الفهرسين بعملية BITMAP AND.

- Loan.Approval_Status (ثلاث قيم: PENDING / APPROVED / REJECTED): تتغير مرة واحدة في عمر القرض، ومفيد لتقارير إدارة المخاطر حسب حالة القرض.

- Employee.Position (أربع قيم): قيم قليلة وجدول نادر التعديل، لكن الجدول صغير فالفائدة العملية محدودة.

**حقول مرشحة نظرياً لكن لا ننصح بها:**

- Transactions.Transaction_Type (ثلاث قيم): جدول الحركات هو الأكثر إدخالاً متزامناً في النظام (كل سحب وإيداع وتحويل يضيف سطراً)، فقفل مداخل الفهرس يجعل التحويلات المتزامنة تنتظر بعضها. يناسب فقط نسخة تقارير منفصلة (Data Warehouse).

- Loan_Payment.Payment_Status (قيمتان): الجدول يُضاف إليه سطر مع كل قسط فهو جدول OLTP، كما أن تقرير الدفعات المتأخرة يعتمد على الشرط Late_Fee > 0 وهو شرط مجال وليس مساواة.

**حقول غير مناسبة:**

- المفاتيح الأساسية والحقول الفريدة (Account_Number, Card_Number, Email, IBAN_Number): كل قيمة فريدة، فعدد السلاسل يساوي عدد الأسطر، والـ B-tree أصغر وأسرع.

- Account.Balance: قيم كثيرة جداً ويتعدل مع كل عملية، وهي أسوأ حالة للقفل.

- المبالغ والتواريخ (Amount, Transaction_Date, Payment_Date): قيم مستمرة كثيرة، والاستعلامات عليها مجالات (BETWEEN).

ملاحظة:فهارس Bitmap ميزة خاصة بـ Enterprise Edition، ونسخة Oracle 11g Express Edition المستخدمة لا تدعمها (Bit-mapped indexes = FALSE في v$option، وتعطي تعليمة الإنشاء الخطأ ORA-00439)، لذلك اقتصرت هذه النقطة على تحديد الحقول المناسبة مع الأسباب.

## البيانات التجريبية الموسّعة وتحسين الاستعلامات

القسم الثاني، النقطتان 9 و10. أُجريت التجربة على Oracle Database 11g XE ‏(11.2.0.2.0) مستخدمين المخطط `HOMEWORKU`. جميع القياسات الواردة في هذا القسم مأخوذة من تشغيل المشروع على Oracle.

### البيانات التجريبية الموسّعة (Bulk Seed)

احتوت البيانات الأساسية على 13 دفعة قرض. جهّزنا مجموعة أكبر لاختبار أداء استعلام عميل واحد وتقرير يشمل عدداً كبيراً من القروض. نفّذنا [سكربت Bulk Seed](../sql/12_bulk_seed.sql) بعد إنشاء المخطط وتحميل البيانات الأساسية.

| الجدول | الصفوف المضافة |
|---|---:|
| `CUSTOMER` | 1,000 |
| `ACCOUNT` | 1,000 |
| `CUSTOMER_ACCOUNT` | 1,000 |
| `CARD` | 1,000 |
| `LOAN` | 2,000 |
| `LOAN_PAYMENT` | 80,000 |
| `TRANSACTIONS` | 1,000 |

ولّدنا لكل عميل حساباً يملكه بنسبة 100%، وقرضين موافقاً عليهما، و40 دفعة لكل قرض. كل دفعة رابعة سُدّدت بعد موعدها بخمسة أيام ولها غرامة موجبة، فظهرت 20,000 دفعة متأخرة و60,000 دفعة في موعدها ضمن البيانات المضافة. حُسب الرصيد المتبقي من أصل القرض بطرح مجموع الدفعات حتى الدفعة الحالية.

فحص السكربت المساحة المتبقية من حصة المستخدم والمعرّفات الموجودة قبل الإدخال. تبدأ معرّفات مجموعة الاختبار من `100000`، ويحمي فحص النطاق من إعادة إدخالها. كانت المساحة المتبقية `98.375 MB` قبل التحميل و`90.063 MB` بعده، من حصة قدرها `100 MB`. وبعد جمع إحصاءات المخطّط بـ`DBMS_STATS`، أظهر Oracle أن جدول `LOAN_PAYMENT` أصبح يحوي **80,013 صفاً** وإحصاء `BLOCKS` قدره **748**. [خرج Bulk Seed](../bulk_seed_output.log)

### طريقة قياس الأداء

استخرجنا [خطتي التنفيذ قبل الفهارس](../s2_09_10_before_indexes_output.log) للنقطتين معاً بعد تحميل البيانات وجمع الإحصاءات. كانت الفهارس الموجودة على جداول الاستعلامات في هذه المرحلة هي فهارس المفاتيح الأساسية وقيود `UNIQUE`.

- استخدمنا `EXPLAIN PLAN` وعرضنا الخطة بـ`DBMS_XPLAN.DISPLAY`. حقل `Cost` يعبّر عن تقدير الـOptimizer لتكلفة الخطة.
- استخدمنا `SET AUTOTRACE TRACEONLY STATISTICS` لجلب النتائج كاملة وقياس `consistent gets`، أي القراءات المنطقية للكتل. ثبّتنا `ARRAYSIZE` عند 100، واعتمدنا الجولة الثانية بعد جولة أولى لتهيئة الذاكرة المؤقتة.
- كانت `physical reads` تساوي صفراً في الجولات المقارنة ضمن حالة الـBuffer Cache أثناء التجربة. اعتمدت المقارنة على القراءات المنطقية بدلاً من الزمن المتأثر بحالة البيئة.

[قياسات AUTOTRACE قبل الفهارس](../s2_09_10_before_indexes_stats.log)

### النقطة 9 — دفعات قروض عميل معيّن

يعرض الاستعلام دفعات قروض العميل `100000` بترتيب تاريخ الدفعة ورقمها. أُجري الربط بين `CUSTOMER` و`LOAN` بواسطة رقم العميل، ثم مع `LOAN_PAYMENT` بواسطة رقم القرض ورقم العميل. أعاد الاستعلام **80 دفعة** لقرضين في القياسين.

```sql
SELECT c.Customer_ID,
       c.First_Name || ' ' || c.Last_Name AS Full_Name,
       l.Loan_ID, l.Loan_Amount,
       lp.Payment_ID, lp.Payment_Date, lp.Payment_Amount,
       lp.Remaining_Balance, lp.Payment_Status,
       NVL(lp.Late_Fee, 0) AS Late_Fee
FROM Customer c
JOIN Loan l
  ON l.Customer_ID = c.Customer_ID
JOIN Loan_Payment lp
  ON lp.Loan_ID = l.Loan_ID
 AND lp.Customer_ID = c.Customer_ID
WHERE c.Customer_ID = 100000
ORDER BY lp.Payment_Date, lp.Payment_ID;
```

قبل الفهارس استخدم Oracle المفتاح الأساسي للوصول إلى العميل، وقرأ جدولي `LOAN` و`LOAN_PAYMENT` بعملية `TABLE ACCESS FULL`. كانت التكلفة المقدّرة لعملية قراءة `LOAN_PAYMENT` وحدها `205`، وكانت تكلفة الاستعلام الإجمالية `213`.

```sql
CREATE INDEX idx_loan_customer_cov
ON Loan (Customer_ID, Loan_ID, Loan_Amount);

CREATE INDEX idx_lp_customer_loan_cov
ON Loan_Payment (
    Customer_ID, Loan_ID, Payment_Date, Payment_ID,
    Payment_Amount, Remaining_Balance, Payment_Status, Late_Fee
);
```

جعلنا `Customer_ID` في بداية الفهرسين لأن الاستعلام يبحث عن عميل واحد. أضفنا `Loan_ID` للربط، ثم أعمدة العرض والترتيب لتغطية ما يحتاجه الاستعلام من كل جدول. بعد إنشاء الفهرسين استخدم Oracle `INDEX RANGE SCAN` لكليهما وقرأ القروض والدفعات منهما مباشرة. بقي الوصول إلى صف العميل لجلب الاسم، وبقي ترتيب الدفعات عبر القرضين في الذاكرة.

انخفضت التكلفة المقدّرة من **213 إلى 8**. انخفضت القراءات المنطقية من **712 إلى 8**، أي نحو **98.9%**. بلغ مجموع حجم الفهرسين `5.125 MB`. [السكربت](../sql/s2_09_loan_payments.sql) · [الخرج بعد الفهارس](../s2_09_loan_payments_output.log)

### النقطة 10 — التقرير اليومي للقروض المتأخرة

يعرض التقرير لكل عميل وقرض رقم العميل واسمه الكامل، ورقم القرض وقيمته، وعدد الدفعات المتأخرة، وإجمالي غراماتها، وتاريخ آخر دفعة متأخرة. يُشغّل التقرير يومياً ويلخّص الدفعات المتأخرة المسجّلة. يبدأ التقرير بالقرض الأعلى في إجمالي الغرامة، ويستخدم رقم القرض لترتيب القروض المتساوية.

```sql
SELECT c.Customer_ID,
       c.First_Name || ' ' || c.Last_Name AS Full_Name,
       l.Loan_ID,
       l.Loan_Amount,
       COUNT(*) AS Late_Payment_Count,
       SUM(lp.Late_Fee) AS Total_Late_Fees,
       MAX(lp.Payment_Date) AS Last_Late_Payment_Date
FROM Loan_Payment lp
JOIN Loan l
  ON l.Loan_ID = lp.Loan_ID
 AND l.Customer_ID = lp.Customer_ID
JOIN Customer c
  ON c.Customer_ID = l.Customer_ID
WHERE lp.Payment_Status = 'LATE'
  AND lp.Late_Fee > 0
  AND lp.Payment_Date > lp.Account_Cut_Off_Date
GROUP BY c.Customer_ID, c.First_Name, c.Last_Name, l.Loan_ID, l.Loan_Amount
ORDER BY Total_Late_Fees DESC, l.Loan_ID;
```

في الخطة الأصلية، مسح Oracle الجداول الثلاثة بالكامل. كانت قراءة `LOAN_PAYMENT` أكبر جزء من التكلفة المقدّرة بقيمة `205`. بعد التصفية والربط، استخدم Oracle `HASH GROUP BY` لحساب ملخّص كل قرض و`SORT ORDER BY` لترتيب النتيجة.

```sql
CREATE INDEX idx_lp_late_report_cov
ON Loan_Payment (
    Payment_Status, Late_Fee, Loan_ID, Customer_ID,
    Payment_Date, Account_Cut_Off_Date
);

CREATE INDEX idx_customer_name_cov
ON Customer (Customer_ID, First_Name, Last_Name);
```

وضعنا `Payment_Status` أولاً لأن شرطه مساواة، و`Late_Fee` ثانياً لأن شرطه نطاق ويُستخدم أيضاً في الجمع. يحتوي فهرس الدفعات كذلك على مفتاحَي الربط وتاريخَي الدفع والاستحقاق، فيمكن تطبيق شرط التأخير وحساب `MAX(Payment_Date)` من الفهرس. يغطي فهرس العملاء رقم العميل والاسم، ويغطي فهرس `IDX_LOAN_CUSTOMER_COV` من النقطة 9 أعمدة القرض، لذلك أعدنا استخدامه.

| المرحلة | `Cost` التقديري | القراءات المنطقية الفعلية | الصفوف المُعادة |
|---|---:|---:|---:|
| قبل أي فهرس إضافي | 220 | 737 | 2,003 |
| بعد فهرسي النقطة 9 | 219 | 734 | 2,003 |
| بعد فهرسي النقطة 10 | 155 | 560 | 2,003 |

في القياس الوسيط قرأ Oracle فهرس القروض وبقي المسح الكامل على جدولي العملاء والدفعات. في القياس الأخير استخدم `INDEX FAST FULL SCAN` على الفهارس الثلاثة، وطبّق شروط الدفعات على بيانات الفهرس. بذلك خرجت بيانات التقرير من الفهارس مباشرة. بقي التجميع والترتيب، وانخفضت القراءات المنطقية بنحو **24.0%** مقارنة بالقياس الأصلي. شغل الفهرسان الجديدان `5.125 MB`، وبقي `79.813 MB` من حصة المستخدم بعد فهارس النقطتين.

قارنا صفوف التقرير كاملة بين القياس الوسيط والقياس الأخير، فتطابق **2,003 صف** بالقيم والترتيب. ومن صفوف البيانات الأساسية التي ظهرت في الناتج:

| العميل | القرض | قيمته | الدفعات المتأخرة | مجموع الغرامات | آخر دفعة متأخرة |
|---|---:|---:|---:|---:|---|
| Khaled Ibrahim | 3 | 30,000 | 3 | 200 | 2026-04-30 |
| Ahmad Haddad | 1 | 50,000 | 2 | 125 | 2026-05-20 |
| Omar Saleh | 2 | 20,000 | 1 | 25 | 2026-03-05 |

[تعريف الفهارس](../sql/s2_10_covering_indexes.sql) · [سكربت التقرير والقياس](../sql/s2_10_late_loan_report.sql) · [الخرج الوسيط](../s2_10_after_s2_09.log) · [الخرج النهائي](../s2_10_after_s2_10.log)

### اللقطات المطلوبة للتقرير والمناقشة

تُؤخذ اللقطات من النتائج المحفوظة في VS Code، ويظهر في كل لقطة عنوان المرحلة والجزء الذي يدعم النتيجة. تكفي لقطة لكل مقطع أدناه، ويمكن وضع لقطة الخطة ولقطة الإحصاءات بجانب بعضهما لكل نقطة.

| المطلوب إظهاره | مكانه في سجل التنفيذ |
|---|---|
| عدد الصفوف المضافة وتوزيع الدفعات والحصة المتبقية | [Bulk Seed، من `Bulk row counts` إلى `Quota after bulk load`](../bulk_seed_output.log#L20) |
| خطة النقطة 9 قبل الفهرسة و`Cost = 213` | [خط الأساس، خطة النقطة 9](../s2_09_10_before_indexes_output.log#L27) |
| خطة النقطة 9 بعد الفهرسة و`INDEX RANGE SCAN` | [خرج النقطة 9، الخطة بعد الفهرسة](../s2_09_loan_payments_output.log#L60) |
| قراءات النقطة 9 قبل وبعد، `712 → 8` | [الجولة الثانية قبل](../s2_09_10_before_indexes_stats.log#L19) و[الجولة الثانية بعد](../s2_09_loan_payments_output.log#L112) |
| خطة النقطة 10 قبل الفهرسة و`Cost = 220` | [خط الأساس، خطة النقطة 10](../s2_09_10_before_indexes_output.log#L68) |
| خطة النقطة 10 بعد الفهرسة وقراءة الفهارس الثلاثة | [خرج النقطة 10، الخطة النهائية](../s2_10_after_s2_10.log#L34) |
| قراءات النقطة 10 قبل وبعد، `737 → 560` | [الجولة الثانية قبل](../s2_09_10_before_indexes_stats.log#L53) و[الجولة الثانية بعد](../s2_10_after_s2_10.log#L84) |
| مثال حقيقي لصفوف التقرير مرتبة حسب مجموع الغرامات | [الصفوف المحفوظة في الخرج النهائي](../s2_10_after_s2_10.log#L101) |
