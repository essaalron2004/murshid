# مرشد - تقرير تحليل المرحلة 0
## نتائج فحص قاعدة البيانات

---

## ✅ ما هو موجود بالفعل (لا تحتاج إضافة)

| العنصر | الحالة | التفاصيل |
|--------|--------|----------|
| `audit_logs` | ✅ موجود | user_id, action, table_name, old/new_values, ip_address |
| `notifications` | ✅ موجود | FCM support, types enum, is_read, data JSONB |
| `student_cases.status` | ✅ موجود | ENUM: open/active/closed/referred/suspended |
| `sync_queue` | ✅ موجود | كامل مع conflict handling |
| Indexes الأساسية | ✅ موجودة | على كل الجداول الرئيسية |
| `early_warnings` | ✅ موجود | نظام التحذير المبكر كامل |
| `counselor_evaluations` | ✅ موجود | ربط المشرف بالمرشد |

---

## ❌ ما كان ناقصاً (تم إضافته في 00_additions.sql)

| العنصر | الملاحظة |
|--------|----------|
| `counseling_sessions.status` | كان يوجد فقط `sync_status` - تم إضافة `status` للـ workflow |
| `permissions` table | لم يكن موجوداً - تم إنشاؤه مع 17 صلاحية |
| `role_permissions` table | لم يكن موجوداً - تم ربط كل دور بصلاحياته |
| `attachments` table | لم يكن موجوداً - تم إنشاؤه لـ sessions/cases/students |
| `deleted_at` | Soft delete لم يكن موجوداً - تم إضافته لـ 4 جداول |

---

## 🗃️ الجداول الكاملة (20 + إضافات = 22 جدول)

```
directorates          → المديريات التعليمية
schools               → المدارس
users                 → المستخدمون (كل الأدوار)
refresh_tokens        → JWT Refresh Tokens
audit_logs            → سجل العمليات الكامل ✅
students              → الطلاب + soft delete ✅
counseling_sessions   → الجلسات + workflow status ✅
student_cases         → الحالات + soft delete ✅
guidance_programs     → البرامج الإرشادية
collective_guidance_sessions → الجلسات الجمعية
attendance_records    → الحضور والغياب
behavior_records      → السلوك
appointments          → المواعيد
iep_plans             → خطط التربية الخاصة
iep_goals             → أهداف الخطط
counselor_evaluations → تقييمات المرشدين
notifications         → الإشعارات ✅
reports               → التقارير
sync_queue            → قائمة المزامنة
early_warnings        → التحذيرات المبكرة
permissions           → الصلاحيات [جديد] ✅
role_permissions      → ربط الأدوار بالصلاحيات [جديد] ✅
attachments           → المرفقات [جديد] ✅
```

---

## 🚀 ترتيب تنفيذ الملفات

```sql
-- على قاعدة البيانات الموجودة نفذ بالترتيب:
\i 00_additions.sql              -- الإضافات الجديدة (هذا الملف)
\i 01_schema.sql                 -- الـ Schema الأصلي (سبق تنفيذه)
\i 02_functions_triggers_views.sql
\i 03_seed_data.sql
\i 04_erd_documentation.sql
```

**⚠️ إذا كانت القاعدة فارغة:** نفّذ `01_schema.sql` أولاً ثم `00_additions.sql`
**⚠️ إذا كانت القاعدة تحتوي بيانات:** نفّذ `00_additions.sql` فقط

---

## 🎯 الخطوة القادمة: Laravel Setup

```bash
# 1. إنشاء المشروع
laravel new murshid-backend --no-interaction

# 2. .env
DB_CONNECTION=pgsql
DB_HOST=127.0.0.1
DB_PORT=5432
DB_DATABASE=murshid_db
DB_USERNAME=murshid_user
DB_PASSWORD=your_password

# 3. تثبيت الحزم
composer require laravel/sanctum
composer require spatie/laravel-permission

# 4. ⚠️ لا تستخدم migrations - القاعدة جاهزة
# فقط أنشئ Models:
php artisan make:model Student
php artisan make:model CounselingSession
php artisan make:model StudentCase
php artisan make:model User  # موجود بالفعل

# 5. اختبر الاتصال
php artisan tinker
>>> DB::select('SELECT COUNT(*) FROM users');
```

---

## 📋 Models التي تحتاجها في Laravel

```php
// app/Models/Student.php
protected $table = 'students';
protected $primaryKey = 'id';
public $incrementing = false;
protected $keyType = 'string';
use SoftDeletes; // deleted_at موجود الآن

// app/Models/CounselingSession.php
protected $table = 'counseling_sessions';
// ... نفس الإعدادات
```

---

## ⏱️ الوقت المتبقي للمرحلة 0

| المهمة | الوقت |
|--------|-------|
| تنفيذ `00_additions.sql` | 5 دقائق |
| إنشاء Laravel + .env | 10 دقائق |
| إنشاء Models الأساسية | 15 دقائق |
| اختبار الاتصال | 5 دقائق |
| **المجموع** | **35 دقيقة** |

