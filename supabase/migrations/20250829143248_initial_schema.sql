-- Enum types for standardized roles and content
CREATE TYPE public.user_role AS ENUM ('student', 'teacher', 'school_admin', 'super_admin');
CREATE TYPE public.subscription_tier AS ENUM ('free', 'pro_teacher', 'school_plan');

-- Users Table (extends auth.users)
CREATE TABLE public.users (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name TEXT NOT NULL,
    role public.user_role NOT NULL,
    gender TEXT,
    location TEXT,
    school_id UUID, -- Will reference public.schools later
    district TEXT,
    subjects TEXT[],
    experience_years INT,
    rank TEXT,
    date_of_birth DATE,
    class_grade TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ
);
-- RLS Policy for users: Users can only see and edit their own data.
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow individual user access to their own data" ON public.users FOR ALL USING (auth.uid() = id);

-- Schools Table
CREATE TABLE public.schools (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL UNIQUE,
    region TEXT,
    district TEXT,
    subscription public.subscription_tier NOT NULL DEFAULT 'free',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
-- RLS Policy for schools: All authenticated users can read schools.
ALTER TABLE public.schools ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow read access to all authenticated users" ON public.schools FOR SELECT USING (auth.role() = 'authenticated');

-- Add the foreign key constraint from users to schools
ALTER TABLE public.users ADD CONSTRAINT fk_school FOREIGN KEY (school_id) REFERENCES public.schools(id);

-- Immutable Audit Log Table
CREATE TABLE public.audit_log (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID REFERENCES public.users(id),
    action TEXT NOT NULL,
    details JSONB,
    timestamp TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
-- RLS Policy for audit_log: Only super_admins can read. All users can insert.
ALTER TABLE public.audit_log ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow super_admin read access" ON public.audit_log FOR SELECT USING ((SELECT role FROM public.users WHERE id = auth.uid()) = 'super_admin');
CREATE POLICY "Allow insert for all users" ON public.audit_log FOR INSERT WITH CHECK (true);