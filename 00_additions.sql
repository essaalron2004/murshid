-- ============================================================
-- مرشد - إضافات المرحلة 0
-- تُنفَّذ مرة واحدة فقط على قاعدة البيانات الموجودة
-- ============================================================

-- ================================================
-- 1. Workflow Status في counseling_sessions
-- ================================================
-- إضافة حقل status (pending/in_progress/completed/cancelled)
ALTER TABLE counseling_sessions
    ADD COLUMN IF NOT EXISTS status VARCHAR(20)
        NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending','in_progress','completed','cancelled'));

CREATE INDEX IF NOT EXISTS idx_sessions_status
    ON counseling_sessions(status);

-- ================================================
-- 2. RBAC - Permissions & Role Permissions
-- ================================================
CREATE TABLE IF NOT EXISTS permissions (
    id          SERIAL       PRIMARY KEY,
    name        VARCHAR(100) NOT NULL UNIQUE,  -- 'add_session', 'view_reports', ...
    description TEXT,
    group_name  VARCHAR(60),                   -- 'sessions', 'reports', 'students', ...
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS role_permissions (
    role        user_role   NOT NULL,
    permission  VARCHAR(100) NOT NULL REFERENCES permissions(name) ON DELETE CASCADE,
    PRIMARY KEY (role, permission)
);

-- بذر الصلاحيات الأساسية
INSERT INTO permissions (name, description, group_name) VALUES
  -- Students
  ('view_students',      'عرض الطلاب',              'students'),
  ('add_student',        'إضافة طالب',              'students'),
  ('edit_student',       'تعديل بيانات طالب',       'students'),
  -- Sessions
  ('add_session',        'إضافة جلسة إرشادية',     'sessions'),
  ('view_sessions',      'عرض الجلسات',             'sessions'),
  ('edit_session',       'تعديل جلسة',              'sessions'),
  ('delete_session',     'حذف جلسة',                'sessions'),
  -- Cases
  ('view_cases',         'عرض الحالات',             'cases'),
  ('manage_cases',       'إدارة الحالات',            'cases'),
  -- Reports
  ('view_reports',       'عرض التقارير',            'reports'),
  ('generate_reports',   'توليد التقارير',           'reports'),
  -- Users
  ('manage_users',       'إدارة المستخدمين',         'users'),
  ('view_evaluations',   'عرض التقييمات',            'evaluations'),
  ('create_evaluation',  'إنشاء تقييم مرشد',        'evaluations'),
  -- Guidance
  ('manage_programs',    'إدارة البرامج الإرشادية', 'guidance'),
  ('manage_iep',         'إدارة خطط IEP',           'iep')
ON CONFLICT (name) DO NOTHING;

-- تعيين صلاحيات لكل دور
INSERT INTO role_permissions (role, permission) VALUES
  -- المرشد التربوي
  ('school_counselor', 'view_students'),
  ('school_counselor', 'add_student'),
  ('school_counselor', 'edit_student'),
  ('school_counselor', 'add_session'),
  ('school_counselor', 'view_sessions'),
  ('school_counselor', 'edit_session'),
  ('school_counselor', 'view_cases'),
  ('school_counselor', 'manage_cases'),
  ('school_counselor', 'view_reports'),
  ('school_counselor', 'manage_programs'),

  -- معلم التربية الخاصة
  ('sp_teacher', 'view_students'),
  ('sp_teacher', 'manage_iep'),
  ('sp_teacher', 'view_reports'),

  -- مشرف المديرية
  ('district_supervisor', 'view_students'),
  ('district_supervisor', 'view_sessions'),
  ('district_supervisor', 'view_cases'),
  ('district_supervisor', 'view_reports'),
  ('district_supervisor', 'generate_reports'),
  ('district_supervisor', 'view_evaluations'),
  ('district_supervisor', 'create_evaluation'),

  -- رئيس قسم المديرية
  ('district_head', 'view_students'),
  ('district_head', 'view_sessions'),
  ('district_head', 'view_cases'),
  ('district_head', 'view_reports'),
  ('district_head', 'generate_reports'),
  ('district_head', 'manage_users'),
  ('district_head', 'view_evaluations'),

  -- رئيس قسم الوزارة
  ('ministry_dept_head', 'view_students'),
  ('ministry_dept_head', 'view_sessions'),
  ('ministry_dept_head', 'view_cases'),
  ('ministry_dept_head', 'view_reports'),
  ('ministry_dept_head', 'generate_reports'),
  ('ministry_dept_head', 'manage_users')

ON CONFLICT DO NOTHING;

-- ================================================
-- 3. Attachments
-- ================================================
CREATE TABLE IF NOT EXISTS attachments (
    id           UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
    entity_type  VARCHAR(50) NOT NULL,  -- 'session', 'case', 'student', 'iep_plan'
    entity_id    UUID        NOT NULL,
    uploaded_by  UUID        NOT NULL REFERENCES users(id),
    file_name    VARCHAR(255) NOT NULL,
    file_path    TEXT         NOT NULL,  -- S3 / storage path
    file_size    INT,                    -- bytes
    mime_type    VARCHAR(100),
    is_private   BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_attachments_entity
    ON attachments(entity_type, entity_id);

CREATE INDEX IF NOT EXISTS idx_attachments_uploader
    ON attachments(uploaded_by);

-- ================================================
-- 4. Soft Delete
-- (نضيفها للجداول الحيوية فقط)
-- ================================================
ALTER TABLE students           ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ NULL;
ALTER TABLE counseling_sessions ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ NULL;
ALTER TABLE student_cases      ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ NULL;
ALTER TABLE users              ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ NULL;

-- Indexes للأداء عند الفلترة
CREATE INDEX IF NOT EXISTS idx_students_deleted    ON students(deleted_at)            WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_sessions_deleted    ON counseling_sessions(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_cases_deleted       ON student_cases(deleted_at)       WHERE deleted_at IS NULL;

-- ================================================
-- 5. Indexes إضافية للأداء
-- ================================================
CREATE INDEX IF NOT EXISTS idx_sessions_status_counselor
    ON counseling_sessions(counselor_id, status);

CREATE INDEX IF NOT EXISTS idx_sessions_follow_up
    ON counseling_sessions(follow_up_date)
    WHERE follow_up_date IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_students_active
    ON students(school_id, counselor_id)
    WHERE deleted_at IS NULL;

-- ================================================
-- تأكيد الإضافات
-- ================================================
DO $$
BEGIN
  RAISE NOTICE '✅ تمت إضافة: status في counseling_sessions';
  RAISE NOTICE '✅ تمت إضافة: جداول permissions و role_permissions';
  RAISE NOTICE '✅ تمت إضافة: جدول attachments';
  RAISE NOTICE '✅ تمت إضافة: deleted_at في الجداول الحيوية';
  RAISE NOTICE '✅ تمت إضافة: indexes إضافية للأداء';
  RAISE NOTICE '🎯 قاعدة البيانات جاهزة 100% - ابدأ Laravel الآن';
END $$;
