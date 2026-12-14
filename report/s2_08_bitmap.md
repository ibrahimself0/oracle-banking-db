# القسم الثاني - النقطة 8: الجداول والحقول المناسبة لفهارس Bitmap

**السؤال:** حدد الجداول والحقول الممكن بناء Bitmap Indexes عليها مع توضيح الأسباب.

**الكود:** `sql/s2_08_bitmap.sql`، والخرج بيطلع بـ `bitmap_output.log`.

---

## 1. متى نستخدم فهرس Bitmap؟

فهرس الـ B-tree بيخزن لكل قيمة قائمة بعناوين الأسطر (ROWID). أما فهرس الـ Bitmap فبيخزن لكل قيمة متميزة **سلسلة بتات**، فيها بت واحد لكل سطر بالجدول: 1 إذا السطر بيحمل هالقيمة، و0 إذا لأ.

مثال على عمود `Card_Status` بجدول فيه 8 بطاقات:

| القيمة | البتات (سطر 1 ← سطر 8) |
|---|---|
| ACTIVE  | 1 1 1 0 0 1 1 1 |
| BLOCKED | 0 0 0 1 0 0 0 0 |
| EXPIRED | 0 0 0 0 1 0 0 0 |

**شروط مناسبة العمود لفهرس Bitmap:**
1. **عدد القيم المتميزة قليل (Low Cardinality)** مقارنة بعدد الأسطر. بهيك بيكون عدد السلاسل قليل وحجم الفهرس صغير جداً.
2. **الاستعلامات بتجمع أكتر من شرط** بـ AND / OR / NOT، أو بتعمل `COUNT(*)`. أوراكل بيعمل عمليات بتية مباشرة على السلاسل (`BITMAP AND` / `BITMAP OR`) وبيعدّ البتات بدون ما يقرأ الجدول (`BITMAP CONVERSION COUNT`).
3. **الجدول بينقرأ كتير وبينكتب قليل.** هاد أهم شرط بنظام بنكي.

**العيب الأساسي (سبب استبعاد بعض الأعمدة):**
مدخل واحد بفهرس الـ Bitmap بيغطي مجموعة كبيرة من الأسطر. لما جلسة بتعدّل عمود مفهرس أو بتضيف أو بتحذف سطر، بتقفل المدخل كله. وبهيك أي جلسة تانية عم تعدّل سطر تاني بنفس المجال بتضطر تستنى. بنظام OLTP فيه عمليات متزامنة كتيرة، هالشي بيسبب انتظار طويل وممكن يوصل لـ Deadlock (`ORA-00060`).

> ملاحظة مهمة: القفل بيصير **بس** إذا تعدّل العمود المفهرس نفسه، أو إذا انضاف أو انحذف سطر. تعديل عمود تاني بنفس السطر (متل `Balance`) **ما بيلمس** فهرس الـ Bitmap على `Account_Type`.

---

## 2. قياس عدد القيم المتميزة

جمعنا الإحصائيات بـ `DBMS_STATS.GATHER_SCHEMA_STATS`، وبعدين قرينا `NUM_DISTINCT` من `ALL_TAB_COL_STATISTICS`:

```
TABLE_NAME         COLUMN_NAME          NUM_DISTINCT   NUM_ROWS CATEGORY
------------------ -------------------- ------------ ---------- ------------------------------
CARD               CARD_TYPE                       2          8 LOW cardinality (candidate)
LOAN_PAYMENT       PAYMENT_STATUS                  2         13 LOW cardinality (candidate)
ACCOUNT            BRANCH_ID                       2         10 LOW cardinality (candidate)
ACCOUNT            ACCOUNT_TYPE                    2         10 LOW cardinality (candidate)
TRANSACTIONS       TRANSACTION_TYPE                3         20 LOW cardinality (candidate)
CARD               CARD_STATUS                     3          8 LOW cardinality (candidate)
LOAN               APPROVAL_STATUS                 3          6 LOW cardinality (candidate)
EMPLOYEE           POSITION                        4          7 LOW cardinality (candidate)
CARD               CARD_NUMBER                     8          8 HIGH cardinality (B-tree)
CUSTOMER           EMAIL                           8          8 HIGH cardinality (B-tree)
ACCOUNT            ACCOUNT_NUMBER                 10         10 HIGH cardinality (B-tree)
ACCOUNT            BALANCE                        10         10 HIGH cardinality (B-tree)
TRANSACTIONS       AMOUNT                         18         20 HIGH cardinality (B-tree)
TRANSACTIONS       TRANSACTION_DATE               20         20 HIGH cardinality (B-tree)
```

البيانات التجريبية قليلة، فالنسبة بين القيم والأسطر هون ما بتعبّر عن الواقع. الأهم إنه **مجال قيم** الأعمدة المرشحة **ثابت ومحدود بقيد `CHECK`** (2 لـ 4 قيم). يعني مهما كبر الجدول لملايين الأسطر، عدد القيم المتميزة ما بيتغير. أما أعمدة المجموعة التانية فعدد قيمها بيكبر مع عدد الأسطر.

---

## 3. النتيجة: الأعمدة المناسبة

| الجدول | العمود | القيم | السبب |
|---|---|---|---|
| **Account** | `Account_Type` | SAVINGS / CURRENT | قيمتين بس. الحسابات بتنفتح قليل وما حدا بيغيّر نوع حسابه. وتعديل `Balance` المتكرر ما بيلمس هالفهرس |
| **Account** | `Branch_ID` | عدد الفروع (قليل) | مفتاح أجنبي قيمه قليلة جداً، ومفيد لتقارير "حسابات كل فرع" ولدمجه مع `Account_Type` بـ BITMAP AND |
| **Card** | `Card_Type` | DEBIT / CREDIT | قيمتين، والبطاقات بتنضاف قليل |
| **Card** | `Card_Status` | ACTIVE / BLOCKED / EXPIRED | 3 قيم، والحالة بتتغير نادراً (إيقاف أو انتهاء). الاستعلامات متل "البطاقات الفعالة من نوع DEBIT" بتدمج الفهرسين |
| **Loan** | `Approval_Status` | PENDING / APPROVED / REJECTED | 3 قيم، والحالة بتتغير مرة وحدة بعمر القرض. مفيد لتقارير إدارة المخاطر (عدد القروض حسب الحالة) |
| **Employee** | `Position` | 4 قيم | قيم قليلة وجدول نادراً ما بيتعدل. بس الجدول صغير، فمسح كامل للجدول غالباً أرخص من الفهرس، يعني الفائدة العملية محدودة |

## 4. أعمدة مرشحة نظرياً بس **ما منصح** فيها

| الجدول | العمود | السبب |
|---|---|---|
| **Transactions** | `Transaction_Type` | 3 قيم بس. لكن `Transactions` أكتر جدول عليه إدخالات متزامنة بالنظام، لأنه كل سحب وإيداع وتحويل بيضيف سطر. كل إدخال بيقفل مدخل الـ Bitmap، فالتحويلات المتزامنة رح تستنى بعضها. بيناسب بس بنسخة تقارير (Data Warehouse) منفصلة عن النظام الحي |
| **Loan_Payment** | `Payment_Status` | قيمتين، بس الجدول بينضافله سطر مع كل دفعة قسط، فهو جدول OLTP. وتقرير المتأخرات (النقطة 10) بيعتمد على `Late_Fee > 0`، وهاد شرط مجال مو مساواة |

## 5. أعمدة **مو مناسبة** أبداً

| العمود | السبب |
|---|---|
| المفاتيح الأساسية وأعمدة UNIQUE (`Account_Number`، `Card_Number`، `Email`، `IBAN_Number`) | كل قيمة فريدة، فعدد السلاسل بيساوي عدد الأسطر. الـ B-tree أصغر وأسرع |
| `Account.Balance` | قيم كتيرة جداً، وبيتعدل مع كل عملية. أسوأ حالة للقفل |
| `Transactions.Amount`، `Transaction_Date`، تواريخ الدفعات | قيم مستمرة (كثيرة جداً)، والاستعلامات عليها مجالات (BETWEEN) |

---

## 6. التنفيذ على Oracle 11g XE

```sql
SELECT parameter, value FROM v$option WHERE parameter = 'Bit-mapped indexes';

PARAMETER                 VALUE
------------------------- --------
Bit-mapped indexes        FALSE
```

```sql
CREATE BITMAP INDEX bix_card_status ON Card (Card_Status);

ERROR at line 1:
ORA-00439: feature not enabled: Bit-mapped indexes
```

فهارس الـ Bitmap ميزة خاصة بـ **Enterprise Edition**، ونسخة **11g Express Edition** يلي منشتغل عليها ما بتدعمها. لهيك التعليمات الصحيحة للإنشاء موجودة بالسكربت، وأي حدا عنده Enterprise Edition بيقدر ينفذها مباشرة:

```sql
CREATE BITMAP INDEX bix_account_type      ON Account  (Account_Type);
CREATE BITMAP INDEX bix_account_branch    ON Account  (Branch_ID);
CREATE BITMAP INDEX bix_card_type         ON Card     (Card_Type);
CREATE BITMAP INDEX bix_card_status       ON Card     (Card_Status);
CREATE BITMAP INDEX bix_loan_status       ON Loan     (Approval_Status);
CREATE BITMAP INDEX bix_employee_position ON Employee (Position);
```

على Enterprise Edition، الاستعلام التالي بيدمج فهرسين بعملية بتية واحدة:

```sql
SELECT COUNT(*) FROM Card
WHERE Card_Type = 'DEBIT' AND Card_Status = 'ACTIVE';
```

خطة التنفيذ المتوقعة على Enterprise Edition:

```
SELECT STATEMENT
  SORT AGGREGATE
    BITMAP CONVERSION COUNT
      BITMAP AND
        BITMAP INDEX SINGLE VALUE   BIX_CARD_TYPE
        BITMAP INDEX SINGLE VALUE   BIX_CARD_STATUS
```

أما على XE فالخطة ما فيها أي عملية BITMAP، لأنه الفهارس ما انبنت.

> السكربت بيحذف الفهارس بآخره، لحتى تبلّش النقطتين 9 و10 من schema نظيفة بدون فهارس إضافية.
