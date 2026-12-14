# تصميم جداول نظام البنك (القسم الأول - النقطة 10)

- **المالك (Schema):** `homeworku`، والـ Tablespace هي `homeworkts`
- **النسخة:** Oracle 11g XE، فما في `IDENTITY` ولا نوع `JSON` ولا `BOOLEAN` بالجداول
- **الحالة:** مسودة للمراجعة قبل كتابة الـ SQL

> هالملف هو "العقد" بين أعضاء الفريق. أي function أو procedure أو trigger بالقسم الثاني لازم يستخدم
> نفس أسماء الجداول والأعمدة والقيم المسموحة الموجودة هون بالحرف.

---

## 1. اتفاقيات عامة

| الموضوع | القرار |
|---|---|
| الأسماء | نفس أسماء الـ ERD بالضبط. الاستثناء الوحيد هو جدول `Transaction`، اسمه `Transactions`، لتجنب أي لبس مع مفهوم الـ transaction بـ SQL و PL/SQL |
| المفاتيح الأساسية | `NUMBER(10)`، والقيم بتنحط يدوياً بالـ seed |
| المبالغ | `NUMBER(15,2)` |
| النسب المئوية | `NUMBER(5,2)` من 0 لـ 100، يعني `60` معناها 60% (مو 0.6) |
| التواريخ | `DATE`، وبتحمل الوقت كمان (ساعة ودقيقة وثانية) |
| القيم النصية الثابتة (الحالات والأنواع) | أحرف كبيرة (UPPERCASE) مع `CHECK` |
| أسماء القيود | `pk_<table>` و `fk_<child>_<parent>` و `uq_<table>_<col>` و `chk_<table>_<rule>` |
| أرقام الـ seed | كل IDs بالـ seed أصغر من 1000. أي Sequence بيعمله الفريق بعدين يبلش من `1000` |
| الفهارس | **ما منعمل أي فهرس زيادة هلأ**. أوراكل بيعمل فهرس تلقائي للـ PK والـ UNIQUE بس. النقطتين 9 و10 من القسم الثاني طالبين خطة التنفيذ **قبل** الفهارس و**بعدها** |

---

## 2. ترتيب الإنشاء (حسب الاعتمادية)

```
المستوى 1:  Branch ، Customer ، External_Customer         (ما بيعتمدوا على حدا)
المستوى 2:  Employee ، Account ، Loan                      (بيعتمدوا على المستوى 1)
المستوى 3:  Customer_Account                               (Customer + Account)
المستوى 4:  Card ، Loan_Payment                            (بيعتمدوا على Customer_Account)
المستوى 5:  Transactions                                    (Account, External_Customer, Card, Employee)
```
الحذف بيمشي بالترتيب المعكوس.

---

## 3. الجداول

### 3.1 Branch
| العمود | النوع | القيود |
|---|---|---|
| Branch_ID | NUMBER(10) | **PK** |
| Branch_Code | VARCHAR2(10) | NOT NULL, UNIQUE |
| Address | VARCHAR2(200) | NOT NULL |
| Phone | VARCHAR2(20) | |

### 3.2 Customer
| العمود | النوع | القيود |
|---|---|---|
| Customer_ID | NUMBER(10) | **PK** |
| First_Name | VARCHAR2(50) | NOT NULL |
| Last_Name | VARCHAR2(50) | NOT NULL |
| Date_of_Birth | DATE | NOT NULL |
| Address | VARCHAR2(200) | |
| Phone | VARCHAR2(20) | |
| Email | VARCHAR2(100) | UNIQUE |

### 3.3 External_Customer
| العمود | النوع | القيود |
|---|---|---|
| ECustomer_ID | NUMBER(10) | **PK** |
| First_Name | VARCHAR2(50) | NOT NULL |
| Last_Name | VARCHAR2(50) | NOT NULL |
| Bank_Name | VARCHAR2(100) | NOT NULL |
| IBAN_Number | VARCHAR2(34) | NOT NULL, UNIQUE (طول الـ IBAN أقصاه 34 حرف) |
| Account_Number | VARCHAR2(30) | |

### 3.4 Employee
| العمود | النوع | القيود |
|---|---|---|
| Employee_ID | NUMBER(10) | **PK** |
| First_Name | VARCHAR2(50) | NOT NULL |
| Last_Name | VARCHAR2(50) | NOT NULL |
| Position | VARCHAR2(20) | NOT NULL, CHECK IN (`'MANAGER'`, `'TELLER'`, `'LOAN_OFFICER'`, `'CLERK'`) |
| Branch_ID | NUMBER(10) | NOT NULL, **FK → Branch** |

> الـ ERD: كل موظف لازم يتبع لفرع (Mandatory)، وممكن يكون في فرع بلا موظفين.

### 3.5 Account
| العمود | النوع | القيود |
|---|---|---|
| Account_ID | NUMBER(10) | **PK** |
| Account_Number | VARCHAR2(20) | NOT NULL, UNIQUE |
| Account_Type | VARCHAR2(10) | NOT NULL, CHECK IN (`'SAVINGS'`, `'CURRENT'`) |
| Balance | NUMBER(15,2) | NOT NULL, DEFAULT 0, CHECK (Balance >= 0) |
| Opening_Date | DATE | NOT NULL, DEFAULT SYSDATE |
| Branch_ID | NUMBER(10) | NOT NULL, **FK → Branch** |

> `Balance >= 0` حماية إضافية: إذا أي procedure حاول يسحب أكتر من الرصيد بيفشل حتى لو نسي التحقق.

### 3.6 Customer_Account (جدول الربط M:N)
| العمود | النوع | القيود |
|---|---|---|
| Customer_ID | NUMBER(10) | **PK (مركب)**، **FK → Customer** |
| Account_ID | NUMBER(10) | **PK (مركب)**، **FK → Account** |
| Ownership_Share | NUMBER(5,2) | NOT NULL, CHECK (> 0 AND <= 100) |

> المفتاح الأساسي `(Customer_ID, Account_ID)` بيمنع تكرار نفس العميل على نفس الحساب.

### 3.7 Card
| العمود | النوع | القيود |
|---|---|---|
| Card_ID | NUMBER(10) | **PK** |
| Card_Number | VARCHAR2(16) | NOT NULL, **UNIQUE** (مطلوب بالـ ERD) |
| Card_Type | VARCHAR2(10) | NOT NULL, CHECK IN (`'DEBIT'`, `'CREDIT'`) |
| Expiration_Date | DATE | NOT NULL |
| CVV_Code | VARCHAR2(3) | NOT NULL (نص مو رقم، لأنه ممكن يبلش بصفر) |
| Issue_Date | DATE | NOT NULL |
| Card_Status | VARCHAR2(10) | NOT NULL, CHECK IN (`'ACTIVE'`, `'BLOCKED'`, `'EXPIRED'`) |
| Account_ID | NUMBER(10) | NOT NULL, **FK → Account** |
| Customer_ID | NUMBER(10) | NOT NULL, **FK → Customer** |

قيود إضافية:
- `CHECK (Expiration_Date > Issue_Date)`
- **FK مركب `(Customer_ID, Account_ID)` → `Customer_Account`**: بيضمن إنه صاحب البطاقة هو فعلاً من مالكي الحساب المربوط فيها. هالشي بيخدم النقطة 3 من القسم الثاني ("توافق البطاقة مع حسابها").

### 3.8 Loan
| العمود | النوع | القيود |
|---|---|---|
| Loan_ID | NUMBER(10) | **PK** |
| Loan_Amount | NUMBER(15,2) | NOT NULL, CHECK (> 0) |
| Interest_Rate | NUMBER(5,2) | NOT NULL, CHECK (>= 0) - نسبة سنوية % |
| Term | NUMBER(3) | NOT NULL, CHECK (> 0) - بالأشهر |
| Application_Date | DATE | NOT NULL, DEFAULT SYSDATE |
| Approval_Status | VARCHAR2(10) | NOT NULL, DEFAULT `'PENDING'`, CHECK IN (`'PENDING'`, `'APPROVED'`, `'REJECTED'`) |
| Customer_ID | NUMBER(10) | NOT NULL, **FK → Customer** |

### 3.9 Loan_Payment
| العمود | النوع | القيود |
|---|---|---|
| Payment_ID | NUMBER(10) | **PK** |
| Loan_ID | NUMBER(10) | NOT NULL, **FK → Loan** |
| Customer_ID | NUMBER(10) | NOT NULL, **FK → Customer** |
| Account_ID | NUMBER(10) | NOT NULL, **FK → Account** |
| Payment_Date | DATE | NOT NULL, DEFAULT SYSDATE |
| Payment_Amount | NUMBER(15,2) | NOT NULL, CHECK (> 0) |
| Remaining_Balance | NUMBER(15,2) | NOT NULL, CHECK (>= 0) |
| Payment_Status | VARCHAR2(10) | NOT NULL, CHECK IN (`'ON_TIME'`, `'LATE'`) |
| Late_Fee | NUMBER(10,2) | **NULL مسموح** (حسب الـ ERD)، CHECK (>= 0) |
| Account_Cut_Off_Date | DATE | NOT NULL - تاريخ استحقاق القسط |

قيود إضافية:
- **FK مركب `(Customer_ID, Account_ID)` → `Customer_Account`**: الدفعة لازم تنخصم من حساب بيملكه نفس العميل.

معاني الأعمدة (مهمة لزملائنا بالقسم الثاني):
- `Remaining_Balance` = المتبقي من القرض **بعد** هالدفعة = `Loan_Amount - مجموع كل الدفعات لحد هالدفعة`، والفوائد ما منحسبها لتبسيط الحساب.
- الدفعة متأخرة إذا `Payment_Date > Account_Cut_Off_Date`، ووقتها `Payment_Status = 'LATE'` و `Late_Fee > 0`.
- **المتبقي الحالي من قرض** = `Remaining_Balance` لآخر دفعة، أو `Loan_Amount` إذا ما في ولا دفعة.

### 3.10 Transactions
| العمود | النوع | القيود |
|---|---|---|
| Transaction_ID | NUMBER(10) | **PK** |
| Transaction_Date | DATE | NOT NULL, DEFAULT SYSDATE |
| Transaction_Type | VARCHAR2(10) | NOT NULL, CHECK IN (`'WITHDRAWAL'`, `'TRANSFER'`, `'DEPOSIT'`) |
| Amount | NUMBER(15,2) | NOT NULL, CHECK (> 0) |
| Description | VARCHAR2(200) | |
| Sender_Account_ID | NUMBER(10) | NOT NULL, **FK → Account** |
| Receiver_Account_ID | NUMBER(10) | NULL، **FK → Account** |
| ECustomer_ID | NUMBER(10) | NULL، **FK → External_Customer** |
| Card_ID | NUMBER(10) | NULL، **FK → Card** (NULL = بدون بطاقة) |
| Employee_ID | NUMBER(10) | NULL، **FK → Employee** (NULL = عملية ATM / أونلاين) |

**اتفاقية الأعمدة حسب نوع العملية:**

| النوع | Sender_Account_ID | Receiver_Account_ID | ECustomer_ID |
|---|---|---|---|
| DEPOSIT | الحساب يلي انودع فيه | NULL | NULL |
| WITHDRAWAL | الحساب يلي انسحب منه | NULL | NULL |
| TRANSFER داخلي | المرسل | المستقبل | NULL |
| TRANSFER خارجي | المرسل | NULL | العميل الخارجي |

قيود إضافية بتفرض الاتفاقية:
- `chk_trx_parties`: الإيداع والسحب ما إلهم مستقبل ولا عميل خارجي. والتحويل إله **يا** مستقبل داخلي **يا** عميل خارجي، مو التنين مع بعض ومو ولا واحد.
- `chk_trx_diff_acc`: `Receiver_Account_ID <> Sender_Account_ID` (شرط "عدم تطابق الحسابين" بالنقطة 2 من القسم الثاني).

---

## 4. قواعد ما بتنفرض بقيود (Business Rules)

هالقواعد موجودة بالـ ERD بس الـ FK والـ CHECK ما بيقدروا يفرضوها لحالهم. الـ seed رح يحترمها، والـ triggers بالقسم الثاني فيها تفرضها إذا لزم:

1. كل حساب لازم يكون إله **عميل واحد على الأقل** بـ `Customer_Account` (Many Mandatory).
2. مجموع `Ownership_Share` لكل حساب = **100**.
3. كل حساب لازم يكون إله **حركة وحدة على الأقل** بـ `Transactions`.
4. `Loan_Payment.Customer_ID` لازم يساوي `Loan.Customer_ID` لنفس القرض.
5. ما بينعمل دفعات إلا لقرض حالته `'APPROVED'`.
6. البطاقة يلي `Expiration_Date` تبعها مضى المفروض تكون حالتها `'EXPIRED'`.

---

## 5. ملخص العلاقات (من الـ ERD)

| العلاقة | النوع | التنفيذ |
|---|---|---|
| Branch → Account | 1 : N (الحساب Mandatory) | `Account.Branch_ID NOT NULL` |
| Branch → Employee | 1 : N (الموظف Mandatory) | `Employee.Branch_ID NOT NULL` |
| Customer ↔ Account | M : N | جدول `Customer_Account` |
| Customer → Loan | 1 : N | `Loan.Customer_ID NOT NULL` |
| Loan → Loan_Payment | 1 : N | `Loan_Payment.Loan_ID NOT NULL` |
| Customer → Loan_Payment | 1 : N | `Loan_Payment.Customer_ID NOT NULL` |
| Account → Loan_Payment | 1 : N | `Loan_Payment.Account_ID NOT NULL` |
| Account → Card | 1 : N | `Card.Account_ID NOT NULL` |
| Customer → Card | 1 : N | `Card.Customer_ID NOT NULL` |
| Account → Transactions | 1 : N | `Sender_Account_ID NOT NULL` و `Receiver_Account_ID` nullable |
| Card → Transactions | 0..1 : N | `Card_ID` nullable |
| Employee → Transactions | 0..1 : N | `Employee_ID` nullable |
| External_Customer → Transactions | 0..1 : N | `ECustomer_ID` nullable |
