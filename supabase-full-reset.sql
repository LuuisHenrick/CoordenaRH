-- ============================================================
-- RH SELECT - ATS PLATFORM
-- SCRIPT COMPLETO: RESET + SCHEMA + SEED + USERS
-- Execute este script inteiro no Supabase SQL Editor
-- ============================================================

-- ============================================================
-- PARTE 0: LIMPAR TUDO
-- ============================================================

-- Dropar triggers
DROP TRIGGER IF EXISTS update_profiles_updated_at ON profiles CASCADE;
DROP TRIGGER IF EXISTS update_companies_updated_at ON companies CASCADE;
DROP TRIGGER IF EXISTS update_areas_updated_at ON areas CASCADE;
DROP TRIGGER IF EXISTS update_jobs_updated_at ON jobs CASCADE;
DROP TRIGGER IF EXISTS update_candidates_updated_at ON candidates CASCADE;
DROP TRIGGER IF EXISTS update_applications_updated_at ON applications CASCADE;
DROP TRIGGER IF EXISTS update_statuses_updated_at ON statuses CASCADE;
DROP TRIGGER IF EXISTS update_followups_updated_at ON followups CASCADE;
DROP TRIGGER IF EXISTS update_schedules_updated_at ON schedules CASCADE;
DROP TRIGGER IF EXISTS update_custom_forms_updated_at ON custom_forms CASCADE;
DROP TRIGGER IF EXISTS update_form_fields_updated_at ON form_fields CASCADE;
DROP TRIGGER IF EXISTS update_email_templates_updated_at ON email_templates CASCADE;
DROP TRIGGER IF EXISTS update_notifications_updated_at ON notifications CASCADE;
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users CASCADE;

-- Dropar tabelas (ordem reversa de dependências)
DROP TABLE IF EXISTS notifications CASCADE;
DROP TABLE IF EXISTS form_submissions CASCADE;
DROP TABLE IF EXISTS form_fields CASCADE;
DROP TABLE IF EXISTS custom_forms CASCADE;
DROP TABLE IF EXISTS email_templates CASCADE;
DROP TABLE IF EXISTS schedules CASCADE;
DROP TABLE IF EXISTS followups CASCADE;
DROP TABLE IF EXISTS timeline_events CASCADE;
DROP TABLE IF EXISTS applications CASCADE;
DROP TABLE IF EXISTS candidates CASCADE;
DROP TABLE IF EXISTS jobs CASCADE;
DROP TABLE IF EXISTS statuses CASCADE;
DROP TABLE IF EXISTS user_areas CASCADE;
DROP TABLE IF EXISTS areas CASCADE;
DROP TABLE IF EXISTS profiles CASCADE;
DROP TABLE IF EXISTS companies CASCADE;

-- Dropar funções
DROP FUNCTION IF EXISTS update_updated_at_column() CASCADE;
DROP FUNCTION IF EXISTS handle_new_user() CASCADE;

-- Limpar usuários demo do auth
DELETE FROM auth.identities WHERE user_id IN (
  SELECT id FROM auth.users WHERE email IN (
    'admin@rhselect.com',
    'ana.costa@rhselect.com',
    'carlos.silva@rhselect.com',
    'fernanda@rhselect.com',
    'roberto@rhselect.com',
    'juliana@rhselect.com'
  )
);
DELETE FROM auth.users WHERE email IN (
  'admin@rhselect.com',
  'ana.costa@rhselect.com',
  'carlos.silva@rhselect.com',
  'fernanda@rhselect.com',
  'roberto@rhselect.com',
  'juliana@rhselect.com'
);

-- ============================================================
-- PARTE 1: FUNÇÕES UTILITÁRIAS
-- ============================================================

CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- ============================================================
-- PARTE 2: TABELAS
-- ============================================================

-- COMPANIES
CREATE TABLE companies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(100) UNIQUE NOT NULL,
    logo_url TEXT,
    primary_color VARCHAR(7) DEFAULT '#3B82F6',
    settings JSONB DEFAULT '{}',
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- PROFILES (linked to auth.users)
CREATE TABLE profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(20),
    role VARCHAR(50) NOT NULL CHECK (role IN ('master', 'rh', 'gestor_area', 'recepcao')),
    avatar_url TEXT,
    is_active BOOLEAN DEFAULT true,
    last_login TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- AREAS
CREATE TABLE areas (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    responsible_id UUID REFERENCES profiles(id),
    email VARCHAR(255),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- USER_AREAS (many-to-many)
CREATE TABLE user_areas (
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    area_id UUID NOT NULL REFERENCES areas(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    PRIMARY KEY (user_id, area_id)
);

-- STATUSES
CREATE TABLE statuses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    name VARCHAR(100) NOT NULL,
    color VARCHAR(7) NOT NULL DEFAULT '#6B7280',
    order_index INT NOT NULL DEFAULT 0,
    is_visible_to_candidate BOOLEAN DEFAULT false,
    notify_candidate BOOLEAN DEFAULT false,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- CUSTOM FORMS
CREATE TABLE custom_forms (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- FORM FIELDS
CREATE TABLE form_fields (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    form_id UUID NOT NULL REFERENCES custom_forms(id) ON DELETE CASCADE,
    field_type VARCHAR(50) NOT NULL,
    label VARCHAR(255) NOT NULL,
    placeholder VARCHAR(255),
    is_required BOOLEAN DEFAULT false,
    order_index INT NOT NULL DEFAULT 0,
    options JSONB,
    validation_rules JSONB,
    help_text TEXT,
    section VARCHAR(255) DEFAULT 'Geral',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- JOBS (vagas)
CREATE TABLE jobs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    area_id UUID NOT NULL REFERENCES areas(id),
    title VARCHAR(255) NOT NULL,
    slug VARCHAR(255) NOT NULL,
    description TEXT,
    requirements TEXT,
    benefits TEXT,
    contract_type VARCHAR(50) CHECK (contract_type IN ('clt', 'pj', 'estagio', 'temporario')),
    salary_range VARCHAR(100),
    location_type VARCHAR(50) CHECK (location_type IN ('presencial', 'remoto', 'hibrido')),
    address TEXT,
    vacancies_count INT DEFAULT 1,
    form_id UUID REFERENCES custom_forms(id),
    status VARCHAR(50) DEFAULT 'open' CHECK (status IN ('open', 'paused', 'closed')),
    opened_at DATE DEFAULT CURRENT_DATE,
    closed_at DATE,
    created_by UUID REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,
    UNIQUE(company_id, slug)
);

-- CANDIDATES
CREATE TABLE candidates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone VARCHAR(20),
    cpf VARCHAR(14),
    birth_date DATE,
    address TEXT,
    cv_url TEXT,
    linkedin_url TEXT,
    source VARCHAR(50) DEFAULT 'link_publico',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,
    UNIQUE(company_id, email)
);

-- FORM SUBMISSIONS
CREATE TABLE form_submissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    form_id UUID NOT NULL REFERENCES custom_forms(id),
    candidate_id UUID REFERENCES candidates(id) ON DELETE SET NULL,
    data JSONB NOT NULL DEFAULT '{}',
    submitted_at TIMESTAMPTZ DEFAULT NOW()
);

-- APPLICATIONS (candidaturas)
CREATE TABLE applications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    candidate_id UUID NOT NULL REFERENCES candidates(id) ON DELETE CASCADE,
    job_id UUID REFERENCES jobs(id) ON DELETE SET NULL,
    area_id UUID REFERENCES areas(id),
    status_id UUID REFERENCES statuses(id),
    rating INT CHECK (rating >= 1 AND rating <= 5),
    form_submission_id UUID REFERENCES form_submissions(id),
    assigned_to UUID REFERENCES profiles(id),
    applied_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- TIMELINE EVENTS
CREATE TABLE timeline_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    application_id UUID NOT NULL REFERENCES applications(id) ON DELETE CASCADE,
    event_type VARCHAR(50) NOT NULL,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    metadata JSONB DEFAULT '{}',
    created_by UUID REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- FOLLOWUPS
CREATE TABLE followups (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    application_id UUID NOT NULL REFERENCES applications(id) ON DELETE CASCADE,
    type VARCHAR(50) DEFAULT 'observacao',
    content TEXT NOT NULL,
    is_private BOOLEAN DEFAULT false,
    attachments JSONB DEFAULT '[]',
    tags TEXT[] DEFAULT '{}',
    created_by UUID REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- SCHEDULES (agendamentos)
CREATE TABLE schedules (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    application_id UUID NOT NULL REFERENCES applications(id) ON DELETE CASCADE,
    type VARCHAR(50) NOT NULL DEFAULT 'entrevista',
    scheduled_at TIMESTAMPTZ NOT NULL,
    duration_minutes INT DEFAULT 60,
    location TEXT,
    interviewers UUID[] DEFAULT '{}',
    notes TEXT,
    status VARCHAR(50) DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'cancelled', 'completed')),
    confirmation_token VARCHAR(255),
    checkin_at TIMESTAMPTZ,
    checkout_at TIMESTAMPTZ,
    created_by UUID REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- EMAIL TEMPLATES
CREATE TABLE email_templates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    subject VARCHAR(255) NOT NULL,
    body TEXT NOT NULL,
    type VARCHAR(50),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- NOTIFICATIONS
CREATE TABLE notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    title VARCHAR(255) NOT NULL,
    message TEXT,
    type VARCHAR(50),
    link TEXT,
    is_read BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- PARTE 3: ÍNDICES
-- ============================================================

CREATE INDEX idx_profiles_company ON profiles(company_id);
CREATE INDEX idx_profiles_email ON profiles(email);
CREATE INDEX idx_profiles_role ON profiles(role);
CREATE INDEX idx_areas_company ON areas(company_id);
CREATE INDEX idx_areas_responsible ON areas(responsible_id);
CREATE INDEX idx_statuses_company ON statuses(company_id);
CREATE INDEX idx_statuses_order ON statuses(company_id, order_index);
CREATE INDEX idx_jobs_company ON jobs(company_id);
CREATE INDEX idx_jobs_area ON jobs(area_id);
CREATE INDEX idx_jobs_slug ON jobs(slug);
CREATE INDEX idx_jobs_status ON jobs(status);
CREATE INDEX idx_candidates_company ON candidates(company_id);
CREATE INDEX idx_candidates_email ON candidates(company_id, email);
CREATE INDEX idx_applications_candidate ON applications(candidate_id);
CREATE INDEX idx_applications_job ON applications(job_id);
CREATE INDEX idx_applications_status ON applications(status_id);
CREATE INDEX idx_applications_area ON applications(area_id);
CREATE INDEX idx_applications_assigned ON applications(assigned_to);
CREATE INDEX idx_timeline_application ON timeline_events(application_id);
CREATE INDEX idx_timeline_created ON timeline_events(created_at);
CREATE INDEX idx_followups_application ON followups(application_id);
CREATE INDEX idx_schedules_application ON schedules(application_id);
CREATE INDEX idx_schedules_date ON schedules(scheduled_at);
CREATE INDEX idx_schedules_status ON schedules(status);
CREATE INDEX idx_form_fields_form ON form_fields(form_id);
CREATE INDEX idx_form_submissions_form ON form_submissions(form_id);
CREATE INDEX idx_form_submissions_candidate ON form_submissions(candidate_id);
CREATE INDEX idx_email_templates_company ON email_templates(company_id);
CREATE INDEX idx_notifications_user ON notifications(user_id);
CREATE INDEX idx_notifications_read ON notifications(user_id, is_read);
CREATE INDEX idx_custom_forms_company ON custom_forms(company_id);

-- ============================================================
-- PARTE 4: TRIGGERS
-- ============================================================

CREATE TRIGGER update_companies_updated_at BEFORE UPDATE ON companies
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_areas_updated_at BEFORE UPDATE ON areas
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_statuses_updated_at BEFORE UPDATE ON statuses
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_jobs_updated_at BEFORE UPDATE ON jobs
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_candidates_updated_at BEFORE UPDATE ON candidates
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_applications_updated_at BEFORE UPDATE ON applications
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_followups_updated_at BEFORE UPDATE ON followups
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_schedules_updated_at BEFORE UPDATE ON schedules
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_custom_forms_updated_at BEFORE UPDATE ON custom_forms
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_form_fields_updated_at BEFORE UPDATE ON form_fields
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_email_templates_updated_at BEFORE UPDATE ON email_templates
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_notifications_updated_at BEFORE UPDATE ON notifications
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- PARTE 5: ROW LEVEL SECURITY (RLS)
-- ============================================================

ALTER TABLE companies ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE areas ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_areas ENABLE ROW LEVEL SECURITY;
ALTER TABLE statuses ENABLE ROW LEVEL SECURITY;
ALTER TABLE jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE candidates ENABLE ROW LEVEL SECURITY;
ALTER TABLE applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE timeline_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE followups ENABLE ROW LEVEL SECURITY;
ALTER TABLE schedules ENABLE ROW LEVEL SECURITY;
ALTER TABLE custom_forms ENABLE ROW LEVEL SECURITY;
ALTER TABLE form_fields ENABLE ROW LEVEL SECURITY;
ALTER TABLE form_submissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE email_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

-- COMPANIES policies
CREATE POLICY "Users can view their company"
    ON companies FOR SELECT
    TO authenticated
    USING (id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

CREATE POLICY "Anon can view companies"
    ON companies FOR SELECT
    TO anon
    USING (is_active = true);

-- PROFILES policies
CREATE POLICY "Users can view profiles of their company"
    ON profiles FOR SELECT
    TO authenticated
    USING (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

CREATE POLICY "Master can insert profiles"
    ON profiles FOR INSERT
    TO authenticated
    WITH CHECK (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

CREATE POLICY "Master can update profiles"
    ON profiles FOR UPDATE
    TO authenticated
    USING (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

CREATE POLICY "Service role can manage profiles"
    ON profiles FOR ALL
    TO service_role
    USING (true)
    WITH CHECK (true);

-- AREAS policies
CREATE POLICY "Users can view areas of their company"
    ON areas FOR SELECT
    TO authenticated
    USING (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

CREATE POLICY "Authorized users can manage areas"
    ON areas FOR ALL
    TO authenticated
    USING (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()))
    WITH CHECK (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

-- USER_AREAS policies
CREATE POLICY "Users can view user_areas of their company"
    ON user_areas FOR SELECT
    TO authenticated
    USING (user_id IN (SELECT id FROM profiles WHERE company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())));

CREATE POLICY "Authorized users can manage user_areas"
    ON user_areas FOR ALL
    TO authenticated
    USING (user_id IN (SELECT id FROM profiles WHERE company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())))
    WITH CHECK (user_id IN (SELECT id FROM profiles WHERE company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())));

-- STATUSES policies
CREATE POLICY "Users can view statuses of their company"
    ON statuses FOR SELECT
    TO authenticated
    USING (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

CREATE POLICY "Anon can view statuses"
    ON statuses FOR SELECT
    TO anon
    USING (is_active = true);

CREATE POLICY "Authorized users can manage statuses"
    ON statuses FOR ALL
    TO authenticated
    USING (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()))
    WITH CHECK (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

-- JOBS policies
CREATE POLICY "Users can view jobs of their company"
    ON jobs FOR SELECT
    TO authenticated
    USING (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

CREATE POLICY "Anon can view open jobs"
    ON jobs FOR SELECT
    TO anon
    USING (status = 'open' AND deleted_at IS NULL);

CREATE POLICY "Authorized users can manage jobs"
    ON jobs FOR ALL
    TO authenticated
    USING (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()))
    WITH CHECK (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

-- CANDIDATES policies
CREATE POLICY "Users can view candidates of their company"
    ON candidates FOR SELECT
    TO authenticated
    USING (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

CREATE POLICY "Anon can insert candidates"
    ON candidates FOR INSERT
    TO anon
    WITH CHECK (true);

CREATE POLICY "Authorized users can manage candidates"
    ON candidates FOR ALL
    TO authenticated
    USING (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()))
    WITH CHECK (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

-- APPLICATIONS policies
CREATE POLICY "Users can view applications of their company"
    ON applications FOR SELECT
    TO authenticated
    USING (
        candidate_id IN (SELECT id FROM candidates WHERE company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()))
    );

CREATE POLICY "Anon can insert applications"
    ON applications FOR INSERT
    TO anon
    WITH CHECK (true);

CREATE POLICY "Authorized users can manage applications"
    ON applications FOR ALL
    TO authenticated
    USING (
        candidate_id IN (SELECT id FROM candidates WHERE company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()))
    )
    WITH CHECK (
        candidate_id IN (SELECT id FROM candidates WHERE company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()))
    );

-- TIMELINE_EVENTS policies
CREATE POLICY "Users can view timeline of their company"
    ON timeline_events FOR SELECT
    TO authenticated
    USING (
        application_id IN (
            SELECT a.id FROM applications a
            JOIN candidates c ON a.candidate_id = c.id
            WHERE c.company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())
        )
    );

CREATE POLICY "Anon can insert timeline events"
    ON timeline_events FOR INSERT
    TO anon
    WITH CHECK (true);

CREATE POLICY "Authorized users can manage timeline"
    ON timeline_events FOR ALL
    TO authenticated
    USING (
        application_id IN (
            SELECT a.id FROM applications a
            JOIN candidates c ON a.candidate_id = c.id
            WHERE c.company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())
        )
    )
    WITH CHECK (
        application_id IN (
            SELECT a.id FROM applications a
            JOIN candidates c ON a.candidate_id = c.id
            WHERE c.company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())
        )
    );

-- FOLLOWUPS policies
CREATE POLICY "Users can view followups of their company"
    ON followups FOR SELECT
    TO authenticated
    USING (
        application_id IN (
            SELECT a.id FROM applications a
            JOIN candidates c ON a.candidate_id = c.id
            WHERE c.company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())
        )
    );

CREATE POLICY "Authorized users can manage followups"
    ON followups FOR ALL
    TO authenticated
    USING (
        application_id IN (
            SELECT a.id FROM applications a
            JOIN candidates c ON a.candidate_id = c.id
            WHERE c.company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())
        )
    )
    WITH CHECK (
        application_id IN (
            SELECT a.id FROM applications a
            JOIN candidates c ON a.candidate_id = c.id
            WHERE c.company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())
        )
    );

-- SCHEDULES policies
CREATE POLICY "Users can view schedules of their company"
    ON schedules FOR SELECT
    TO authenticated
    USING (
        application_id IN (
            SELECT a.id FROM applications a
            JOIN candidates c ON a.candidate_id = c.id
            WHERE c.company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())
        )
    );

CREATE POLICY "Anon can view schedules"
    ON schedules FOR SELECT
    TO anon
    USING (true);

CREATE POLICY "Authorized users can manage schedules"
    ON schedules FOR ALL
    TO authenticated
    USING (
        application_id IN (
            SELECT a.id FROM applications a
            JOIN candidates c ON a.candidate_id = c.id
            WHERE c.company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())
        )
    )
    WITH CHECK (
        application_id IN (
            SELECT a.id FROM applications a
            JOIN candidates c ON a.candidate_id = c.id
            WHERE c.company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())
        )
    );

-- CUSTOM_FORMS policies
CREATE POLICY "Users can view forms of their company"
    ON custom_forms FOR SELECT
    TO authenticated
    USING (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

CREATE POLICY "Anon can view active forms"
    ON custom_forms FOR SELECT
    TO anon
    USING (is_active = true);

CREATE POLICY "Authorized users can manage forms"
    ON custom_forms FOR ALL
    TO authenticated
    USING (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()))
    WITH CHECK (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

-- FORM_FIELDS policies
CREATE POLICY "Users can view form fields"
    ON form_fields FOR SELECT
    TO authenticated
    USING (form_id IN (SELECT id FROM custom_forms WHERE company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())));

CREATE POLICY "Anon can view form fields"
    ON form_fields FOR SELECT
    TO anon
    USING (form_id IN (SELECT id FROM custom_forms WHERE is_active = true));

CREATE POLICY "Authorized users can manage form fields"
    ON form_fields FOR ALL
    TO authenticated
    USING (form_id IN (SELECT id FROM custom_forms WHERE company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())))
    WITH CHECK (form_id IN (SELECT id FROM custom_forms WHERE company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())));

-- FORM_SUBMISSIONS policies
CREATE POLICY "Users can view submissions of their company"
    ON form_submissions FOR SELECT
    TO authenticated
    USING (form_id IN (SELECT id FROM custom_forms WHERE company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())));

CREATE POLICY "Anon can insert submissions"
    ON form_submissions FOR INSERT
    TO anon
    WITH CHECK (true);

CREATE POLICY "Authorized users can manage submissions"
    ON form_submissions FOR ALL
    TO authenticated
    USING (form_id IN (SELECT id FROM custom_forms WHERE company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())))
    WITH CHECK (form_id IN (SELECT id FROM custom_forms WHERE company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())));

-- EMAIL_TEMPLATES policies
CREATE POLICY "Users can view templates of their company"
    ON email_templates FOR SELECT
    TO authenticated
    USING (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

CREATE POLICY "Authorized users can manage templates"
    ON email_templates FOR ALL
    TO authenticated
    USING (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()))
    WITH CHECK (company_id IN (SELECT company_id FROM profiles WHERE id = auth.uid()));

-- NOTIFICATIONS policies
CREATE POLICY "Users can view own notifications"
    ON notifications FOR SELECT
    TO authenticated
    USING (user_id = auth.uid());

CREATE POLICY "Users can update own notifications"
    ON notifications FOR UPDATE
    TO authenticated
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

CREATE POLICY "Authorized users can insert notifications"
    ON notifications FOR INSERT
    TO authenticated
    WITH CHECK (true);

-- ============================================================
-- PARTE 6: SEED DATA (Empresa, Status, Templates)
-- ============================================================

-- Empresa demo
INSERT INTO companies (id, name, slug, primary_color) VALUES
    ('c0000000-0000-0000-0000-000000000001', 'RH Select Demo', 'rh-select-demo', '#3B82F6');

-- Status padrão
INSERT INTO statuses (id, company_id, name, color, order_index, is_visible_to_candidate, notify_candidate) VALUES
    ('50000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'Novo',              '#3B82F6', 1, false, false),
    ('50000000-0000-0000-0000-000000000002', 'c0000000-0000-0000-0000-000000000001', 'Em Análise',        '#F59E0B', 2, true,  false),
    ('50000000-0000-0000-0000-000000000003', 'c0000000-0000-0000-0000-000000000001', 'Pré-Selecionado',   '#8B5CF6', 3, true,  true),
    ('50000000-0000-0000-0000-000000000004', 'c0000000-0000-0000-0000-000000000001', 'Agendado',          '#06B6D4', 4, true,  true),
    ('50000000-0000-0000-0000-000000000005', 'c0000000-0000-0000-0000-000000000001', 'Entrevistado',      '#6366F1', 5, true,  false),
    ('50000000-0000-0000-0000-000000000006', 'c0000000-0000-0000-0000-000000000001', 'Aprovado',          '#10B981', 6, true,  true),
    ('50000000-0000-0000-0000-000000000007', 'c0000000-0000-0000-0000-000000000001', 'Reprovado',         '#EF4444', 7, true,  true),
    ('50000000-0000-0000-0000-000000000008', 'c0000000-0000-0000-0000-000000000001', 'Contratado',        '#059669', 8, true,  true),
    ('50000000-0000-0000-0000-000000000009', 'c0000000-0000-0000-0000-000000000001', 'Banco de Talentos', '#6B7280', 9, false, false);

-- Templates de email
INSERT INTO email_templates (id, company_id, name, subject, body, type) VALUES
    ('d0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001',
     'Confirmação de Candidatura',
     'Recebemos sua candidatura para {{vaga}} - {{empresa}}',
     'Olá {{nome_candidato}},\n\nRecebemos sua candidatura para a vaga de {{vaga}}.\n\nNosso time de RH irá analisar seu perfil e retornaremos em breve.\n\nAtenciosamente,\n{{empresa}}',
     'confirmacao'),
    ('d0000000-0000-0000-0000-000000000002', 'c0000000-0000-0000-0000-000000000001',
     'Agendamento de Entrevista',
     'Entrevista agendada - {{vaga}} - {{empresa}}',
     'Olá {{nome_candidato}},\n\nSua entrevista para a vaga de {{vaga}} foi agendada!\n\nData: {{data_entrevista}}\nHorário: {{hora_entrevista}}\nLocal: {{local}}\n\nPor favor, confirme sua presença.\n\nAtenciosamente,\n{{empresa}}',
     'agendamento'),
    ('d0000000-0000-0000-0000-000000000003', 'c0000000-0000-0000-0000-000000000001',
     'Aprovação',
     'Parabéns! Você foi aprovado(a) - {{empresa}}',
     'Olá {{nome_candidato}},\n\nParabéns! Você foi aprovado(a) no processo seletivo para a vaga de {{vaga}}!\n\nEntraremos em contato para os próximos passos.\n\nAtenciosamente,\n{{empresa}}',
     'aprovacao'),
    ('d0000000-0000-0000-0000-000000000004', 'c0000000-0000-0000-0000-000000000001',
     'Reprovação',
     'Atualização do processo seletivo - {{empresa}}',
     'Olá {{nome_candidato}},\n\nAgradecemos seu interesse na vaga de {{vaga}} e o tempo dedicado ao processo seletivo.\n\nInfelizmente, optamos por seguir com outros candidatos neste momento.\n\nSeu currículo ficará em nosso banco de talentos.\n\nAtenciosamente,\n{{empresa}}',
     'reprovacao');

-- ============================================================
-- PARTE 7: CRIAR USUÁRIOS NO AUTH + PROFILES + SEED COMPLETO
-- ============================================================

-- Criar usuários no auth.users com senha Demo@123456
-- Hash bcrypt de Demo@123456
DO $$
DECLARE
    v_admin_id UUID := 'e0000000-0000-0000-0000-000000000001';
    v_ana_id UUID := 'e0000000-0000-0000-0000-000000000002';
    v_carlos_id UUID := 'e0000000-0000-0000-0000-000000000003';
    v_fernanda_id UUID := 'e0000000-0000-0000-0000-000000000004';
    v_roberto_id UUID := 'e0000000-0000-0000-0000-000000000005';
    v_juliana_id UUID := 'e0000000-0000-0000-0000-000000000006';
    v_company_id UUID := 'c0000000-0000-0000-0000-000000000001';
    v_area_tech UUID := 'a0000000-0000-0000-0000-000000000001';
    v_area_com UUID := 'a0000000-0000-0000-0000-000000000002';
    v_area_edu UUID := 'a0000000-0000-0000-0000-000000000003';
    v_area_adm UUID := 'a0000000-0000-0000-0000-000000000004';
    v_job1 UUID := 'b0000000-0000-0000-0000-000000000001';
    v_job2 UUID := 'b0000000-0000-0000-0000-000000000002';
    v_job3 UUID := 'b0000000-0000-0000-0000-000000000003';
    v_job4 UUID := 'b0000000-0000-0000-0000-000000000004';
    v_job5 UUID := 'b0000000-0000-0000-0000-000000000005';
    v_cand1 UUID := 'ca000000-0000-0000-0000-000000000001';
    v_cand2 UUID := 'ca000000-0000-0000-0000-000000000002';
    v_cand3 UUID := 'ca000000-0000-0000-0000-000000000003';
    v_cand4 UUID := 'ca000000-0000-0000-0000-000000000004';
    v_cand5 UUID := 'ca000000-0000-0000-0000-000000000005';
    v_cand6 UUID := 'ca000000-0000-0000-0000-000000000006';
    v_cand7 UUID := 'ca000000-0000-0000-0000-000000000007';
    v_cand8 UUID := 'ca000000-0000-0000-0000-000000000008';
    v_cand9 UUID := 'ca000000-0000-0000-0000-000000000009';
    v_cand10 UUID := 'ca000000-0000-0000-0000-000000000010';
    v_app1 UUID := 'ab000000-0000-0000-0000-000000000001';
    v_app2 UUID := 'ab000000-0000-0000-0000-000000000002';
    v_app3 UUID := 'ab000000-0000-0000-0000-000000000003';
    v_app4 UUID := 'ab000000-0000-0000-0000-000000000004';
    v_app5 UUID := 'ab000000-0000-0000-0000-000000000005';
    v_app6 UUID := 'ab000000-0000-0000-0000-000000000006';
    v_app7 UUID := 'ab000000-0000-0000-0000-000000000007';
    v_app8 UUID := 'ab000000-0000-0000-0000-000000000008';
    v_app9 UUID := 'ab000000-0000-0000-0000-000000000009';
    v_app10 UUID := 'ab000000-0000-0000-0000-000000000010';
    v_password_hash TEXT := '$2a$10$PwQr8OJxJNq5dK1T9GDvme1XHxCbOGjPHnYq6DXPZ5UqMqx8UuHy2';
BEGIN

    -- ========================================
    -- AUTH USERS
    -- ========================================
    INSERT INTO auth.users (
        id, instance_id, aud, role, email, encrypted_password,
        email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
        created_at, updated_at, confirmation_token, recovery_token,
        email_change_token_new, email_change
    ) VALUES
    (v_admin_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     'admin@rhselect.com', v_password_hash,
     NOW(), '{"provider":"email","providers":["email"]}',
     '{"name":"Admin Master"}',
     NOW(), NOW(), '', '', '', ''),
    (v_ana_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     'ana.costa@rhselect.com', v_password_hash,
     NOW(), '{"provider":"email","providers":["email"]}',
     '{"name":"Ana Paula Costa"}',
     NOW(), NOW(), '', '', '', ''),
    (v_carlos_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     'carlos.silva@rhselect.com', v_password_hash,
     NOW(), '{"provider":"email","providers":["email"]}',
     '{"name":"Carlos Eduardo Silva"}',
     NOW(), NOW(), '', '', '', ''),
    (v_fernanda_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     'fernanda@rhselect.com', v_password_hash,
     NOW(), '{"provider":"email","providers":["email"]}',
     '{"name":"Fernanda Oliveira"}',
     NOW(), NOW(), '', '', '', ''),
    (v_roberto_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     'roberto@rhselect.com', v_password_hash,
     NOW(), '{"provider":"email","providers":["email"]}',
     '{"name":"Roberto Almeida"}',
     NOW(), NOW(), '', '', '', ''),
    (v_juliana_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     'juliana@rhselect.com', v_password_hash,
     NOW(), '{"provider":"email","providers":["email"]}',
     '{"name":"Juliana Martins"}',
     NOW(), NOW(), '', '', '', '');

    -- AUTH IDENTITIES
    INSERT INTO auth.identities (id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at)
    VALUES
    (v_admin_id, v_admin_id, jsonb_build_object('sub', v_admin_id::TEXT, 'email', 'admin@rhselect.com'), 'email', v_admin_id::TEXT, NOW(), NOW(), NOW()),
    (v_ana_id, v_ana_id, jsonb_build_object('sub', v_ana_id::TEXT, 'email', 'ana.costa@rhselect.com'), 'email', v_ana_id::TEXT, NOW(), NOW(), NOW()),
    (v_carlos_id, v_carlos_id, jsonb_build_object('sub', v_carlos_id::TEXT, 'email', 'carlos.silva@rhselect.com'), 'email', v_carlos_id::TEXT, NOW(), NOW(), NOW()),
    (v_fernanda_id, v_fernanda_id, jsonb_build_object('sub', v_fernanda_id::TEXT, 'email', 'fernanda@rhselect.com'), 'email', v_fernanda_id::TEXT, NOW(), NOW(), NOW()),
    (v_roberto_id, v_roberto_id, jsonb_build_object('sub', v_roberto_id::TEXT, 'email', 'roberto@rhselect.com'), 'email', v_roberto_id::TEXT, NOW(), NOW(), NOW()),
    (v_juliana_id, v_juliana_id, jsonb_build_object('sub', v_juliana_id::TEXT, 'email', 'juliana@rhselect.com'), 'email', v_juliana_id::TEXT, NOW(), NOW(), NOW());

    -- ========================================
    -- PROFILES
    -- ========================================
    INSERT INTO profiles (id, company_id, name, email, phone, role) VALUES
    (v_admin_id, v_company_id, 'Admin Master', 'admin@rhselect.com', '(11) 99999-0000', 'master'),
    (v_ana_id, v_company_id, 'Ana Paula Costa', 'ana.costa@rhselect.com', '(11) 98888-1111', 'rh'),
    (v_carlos_id, v_company_id, 'Carlos Eduardo Silva', 'carlos.silva@rhselect.com', '(11) 97777-2222', 'gestor_area'),
    (v_fernanda_id, v_company_id, 'Fernanda Oliveira', 'fernanda@rhselect.com', '(11) 96666-3333', 'gestor_area'),
    (v_roberto_id, v_company_id, 'Roberto Almeida', 'roberto@rhselect.com', '(11) 95555-4444', 'gestor_area'),
    (v_juliana_id, v_company_id, 'Juliana Martins', 'juliana@rhselect.com', '(11) 94444-5555', 'recepcao');

    -- ========================================
    -- AREAS
    -- ========================================
    INSERT INTO areas (id, company_id, name, description, responsible_id, email) VALUES
    (v_area_tech, v_company_id, 'Tecnologia', 'Desenvolvimento de software e infraestrutura', v_carlos_id, 'tech@rhselect.com'),
    (v_area_com, v_company_id, 'Comercial', 'Vendas e relacionamento com clientes', v_fernanda_id, 'comercial@rhselect.com'),
    (v_area_edu, v_company_id, 'Educação', 'Ensino e capacitação', v_roberto_id, 'educacao@rhselect.com'),
    (v_area_adm, v_company_id, 'Administrativo', 'Gestão administrativa e financeira', NULL, 'admin@rhselect.com');

    -- ========================================
    -- USER_AREAS
    -- ========================================
    INSERT INTO user_areas (user_id, area_id) VALUES
    (v_carlos_id, v_area_tech),
    (v_fernanda_id, v_area_com),
    (v_roberto_id, v_area_edu);

    -- ========================================
    -- JOBS (VAGAS)
    -- ========================================
    INSERT INTO jobs (id, company_id, area_id, title, slug, description, requirements, benefits, contract_type, salary_range, location_type, address, vacancies_count, status, created_by) VALUES
    (v_job1, v_company_id, v_area_tech,
     'Desenvolvedor Full Stack Pleno', 'dev-fullstack-pleno',
     'Buscamos um desenvolvedor Full Stack Pleno para atuar em projetos desafiadores utilizando React, Node.js e PostgreSQL.',
     'Experiência com React e Node.js;Conhecimento em PostgreSQL;Inglês intermediário;Git e metodologias ágeis',
     'Vale Refeição;Plano de Saúde;Home Office parcial;Gympass',
     'clt', 'R$ 8.000 - R$ 12.000', 'hibrido', 'São Paulo, SP', 2, 'open', v_ana_id),
    (v_job2, v_company_id, v_area_com,
     'Executivo de Vendas B2B', 'executivo-vendas-b2b',
     'Procuramos um executivo de vendas B2B experiente para expandir nossa carteira de clientes corporativos.',
     'Experiência em vendas B2B;CRM (Salesforce/HubSpot);Inglês avançado;Disponibilidade para viagens',
     'Comissão agressiva;Vale Refeição;Plano de Saúde;Carro corporativo',
     'clt', 'R$ 6.000 - R$ 15.000', 'presencial', 'São Paulo, SP', 1, 'open', v_ana_id),
    (v_job3, v_company_id, v_area_edu,
     'Professor de Inglês', 'professor-ingles',
     'Buscamos professor de inglês com experiência em ensino para adultos e certificação internacional.',
     'Certificação CELTA/DELTA ou equivalente;Experiência com adultos;Fluência em inglês',
     'Horário flexível;Material didático fornecido;Capacitação contínua',
     'pj', 'R$ 50 - R$ 80/hora', 'hibrido', 'Belo Horizonte, MG', 3, 'open', v_ana_id),
    (v_job4, v_company_id, v_area_tech,
     'Estagiário de UX Design', 'estagiario-ux',
     'Oportunidade de estágio em UX Design para estudantes de Design, Computação ou áreas correlatas.',
     'Cursando Design ou áreas relacionadas;Conhecimento em Figma;Portfolio de projetos acadêmicos',
     'Bolsa auxílio;Vale Transporte;Mentoria;Horário flexível',
     'estagio', 'R$ 1.500 - R$ 2.000', 'remoto', NULL, 1, 'open', v_ana_id),
    (v_job5, v_company_id, v_area_adm,
     'Assistente Administrativo', 'assistente-admin',
     'Vaga para assistente administrativo com foco em organização e controle de documentos.',
     'Ensino médio completo;Pacote Office;Organização e proatividade',
     'Vale Refeição;Vale Transporte;Plano de Saúde',
     'clt', 'R$ 2.000 - R$ 2.800', 'presencial', 'São Paulo, SP', 1, 'paused', v_ana_id);

    -- ========================================
    -- CANDIDATES
    -- ========================================
    INSERT INTO candidates (id, company_id, name, email, phone, source) VALUES
    (v_cand1, v_company_id, 'Lucas Mendes', 'lucas.mendes@email.com', '(11) 99111-1001', 'link_publico'),
    (v_cand2, v_company_id, 'Maria Silva', 'maria.silva@email.com', '(11) 99111-1002', 'link_publico'),
    (v_cand3, v_company_id, 'Pedro Santos', 'pedro.santos@email.com', '(31) 99111-1003', 'link_publico'),
    (v_cand4, v_company_id, 'Ana Rodrigues', 'ana.rodrigues@email.com', '(11) 99111-1004', 'link_publico'),
    (v_cand5, v_company_id, 'Rafael Costa', 'rafael.costa@email.com', '(21) 99111-1005', 'link_publico'),
    (v_cand6, v_company_id, 'Juliana Ferreira', 'juliana.ferreira@email.com', '(11) 99111-1006', 'link_publico'),
    (v_cand7, v_company_id, 'Bruno Almeida', 'bruno.almeida@email.com', '(31) 99111-1007', 'banco_talentos'),
    (v_cand8, v_company_id, 'Camila Nascimento', 'camila.nasc@email.com', '(11) 99111-1008', 'link_publico'),
    (v_cand9, v_company_id, 'Diego Oliveira', 'diego.oliveira@email.com', '(21) 99111-1009', 'link_publico'),
    (v_cand10, v_company_id, 'Fernanda Lima', 'fernanda.lima@email.com', '(11) 99111-1010', 'banco_talentos');

    -- ========================================
    -- APPLICATIONS (CANDIDATURAS)
    -- ========================================
    INSERT INTO applications (id, candidate_id, job_id, area_id, status_id, rating, assigned_to, applied_at) VALUES
    (v_app1, v_cand1, v_job1, v_area_tech, '50000000-0000-0000-0000-000000000001', NULL, v_carlos_id, NOW() - INTERVAL '5 days'),
    (v_app2, v_cand2, v_job1, v_area_tech, '50000000-0000-0000-0000-000000000003', 4, v_carlos_id, NOW() - INTERVAL '7 days'),
    (v_app3, v_cand3, v_job3, v_area_edu, '50000000-0000-0000-0000-000000000004', 5, v_roberto_id, NOW() - INTERVAL '3 days'),
    (v_app4, v_cand4, v_job2, v_area_com, '50000000-0000-0000-0000-000000000002', 3, v_fernanda_id, NOW() - INTERVAL '2 days'),
    (v_app5, v_cand5, v_job1, v_area_tech, '50000000-0000-0000-0000-000000000006', 5, v_carlos_id, NOW() - INTERVAL '10 days'),
    (v_app6, v_cand6, v_job2, v_area_com, '50000000-0000-0000-0000-000000000001', NULL, v_fernanda_id, NOW() - INTERVAL '1 day'),
    (v_app7, v_cand7, NULL, NULL, '50000000-0000-0000-0000-000000000009', NULL, NULL, NOW() - INTERVAL '15 days'),
    (v_app8, v_cand8, v_job4, v_area_tech, '50000000-0000-0000-0000-000000000005', 4, v_carlos_id, NOW() - INTERVAL '6 days'),
    (v_app9, v_cand9, v_job3, v_area_edu, '50000000-0000-0000-0000-000000000007', 2, v_roberto_id, NOW() - INTERVAL '8 days'),
    (v_app10, v_cand10, NULL, NULL, '50000000-0000-0000-0000-000000000009', NULL, NULL, NOW() - INTERVAL '20 days');

    -- ========================================
    -- TIMELINE EVENTS
    -- ========================================
    INSERT INTO timeline_events (application_id, event_type, title, description, created_by, created_at) VALUES
    (v_app1, 'created', 'Candidatura recebida', 'Candidatura recebida via link público', NULL, NOW() - INTERVAL '5 days'),
    (v_app2, 'created', 'Candidatura recebida', 'Candidatura recebida via link público', NULL, NOW() - INTERVAL '7 days'),
    (v_app2, 'status_change', 'Status alterado para Em Análise', 'Status alterado por Ana Paula Costa', v_ana_id, NOW() - INTERVAL '6 days'),
    (v_app2, 'status_change', 'Status alterado para Pré-Selecionado', 'Candidato pré-selecionado pelo gestor', v_carlos_id, NOW() - INTERVAL '5 days'),
    (v_app3, 'created', 'Candidatura recebida', 'Candidatura recebida via link público', NULL, NOW() - INTERVAL '3 days'),
    (v_app3, 'status_change', 'Status alterado para Agendado', 'Entrevista agendada', v_roberto_id, NOW() - INTERVAL '2 days'),
    (v_app3, 'schedule', 'Entrevista agendada', 'Entrevista presencial agendada', v_roberto_id, NOW() - INTERVAL '2 days'),
    (v_app5, 'created', 'Candidatura recebida', 'Candidatura recebida via link público', NULL, NOW() - INTERVAL '10 days'),
    (v_app5, 'status_change', 'Status alterado para Aprovado', 'Candidato aprovado para contratação', v_carlos_id, NOW() - INTERVAL '4 days'),
    (v_app9, 'status_change', 'Status alterado para Reprovado', 'Candidato não atendeu aos requisitos mínimos', v_roberto_id, NOW() - INTERVAL '5 days');

    -- ========================================
    -- FOLLOWUPS
    -- ========================================
    INSERT INTO followups (application_id, type, content, is_private, created_by, created_at) VALUES
    (v_app2, 'observacao', 'Currículo muito bom, experiência relevante com React e Node.js. Encaminhar para entrevista técnica.', false, v_carlos_id, NOW() - INTERVAL '5 days'),
    (v_app3, 'ligacao', 'Conversei com o candidato por telefone. Disponível para entrevista presencial na próxima semana.', false, v_roberto_id, NOW() - INTERVAL '2 days'),
    (v_app4, 'observacao', 'Perfil interessante mas experiência em B2B limitada. Avaliar melhor na entrevista.', true, v_fernanda_id, NOW() - INTERVAL '1 day'),
    (v_app5, 'entrevista', 'Excelente desempenho na entrevista técnica. Demonstrou sólido conhecimento em arquitetura de sistemas. Recomendo contratação.', false, v_carlos_id, NOW() - INTERVAL '4 days');

    -- ========================================
    -- SCHEDULES (AGENDAMENTOS)
    -- ========================================
    INSERT INTO schedules (application_id, type, scheduled_at, duration_minutes, location, notes, status, created_by) VALUES
    (v_app3, 'entrevista', (CURRENT_DATE + INTERVAL '10 hours')::TIMESTAMPTZ, 60, 'Sala de Reuniões 3 - Sede BH', 'Trazer portfolio de aulas', 'confirmed', v_roberto_id),
    (v_app2, 'entrevista', (CURRENT_DATE + INTERVAL '14 hours')::TIMESTAMPTZ, 90, 'https://meet.google.com/abc-defg-hij', 'Entrevista técnica - coding challenge', 'pending', v_carlos_id),
    (v_app4, 'entrevista', (CURRENT_DATE + INTERVAL '1 day' + INTERVAL '9 hours')::TIMESTAMPTZ, 60, 'Escritório SP - Sala 5', 'Primeira entrevista comercial', 'pending', v_fernanda_id),
    (v_app8, 'teste', (CURRENT_DATE + INTERVAL '2 days' + INTERVAL '15 hours')::TIMESTAMPTZ, 120, 'https://meet.google.com/xyz-uvwk-lmn', 'Teste prático de UX - redesign de tela', 'pending', v_carlos_id);

    -- ========================================
    -- NOTIFICATIONS
    -- ========================================
    INSERT INTO notifications (user_id, title, message, type, link, is_read) VALUES
    (v_carlos_id, 'Novo candidato', 'Lucas Mendes se candidatou para Dev Full Stack Pleno', 'new_application', '/candidatos', false),
    (v_ana_id, 'Candidato aprovado', 'Rafael Costa foi aprovado para Dev Full Stack Pleno', 'status_change', '/candidatos', false),
    (v_roberto_id, 'Entrevista hoje', 'Pedro Santos tem entrevista agendada para hoje às 10:00', 'schedule_reminder', '/candidatos', false),
    (v_juliana_id, 'Agenda do dia', 'Você tem 2 entrevistas agendadas para hoje', 'daily_summary', '/dashboard', true);

END $$;

-- ============================================================
-- VERIFICAÇÃO FINAL
-- ============================================================
DO $$
DECLARE
    v_count INT;
BEGIN
    SELECT COUNT(*) INTO v_count FROM auth.users WHERE email LIKE '%@rhselect.com';
    RAISE NOTICE '✅ Auth users: %', v_count;

    SELECT COUNT(*) INTO v_count FROM profiles;
    RAISE NOTICE '✅ Profiles: %', v_count;

    SELECT COUNT(*) INTO v_count FROM areas;
    RAISE NOTICE '✅ Areas: %', v_count;

    SELECT COUNT(*) INTO v_count FROM jobs;
    RAISE NOTICE '✅ Jobs: %', v_count;

    SELECT COUNT(*) INTO v_count FROM candidates;
    RAISE NOTICE '✅ Candidates: %', v_count;

    SELECT COUNT(*) INTO v_count FROM applications;
    RAISE NOTICE '✅ Applications: %', v_count;

    SELECT COUNT(*) INTO v_count FROM statuses;
    RAISE NOTICE '✅ Statuses: %', v_count;

    SELECT COUNT(*) INTO v_count FROM timeline_events;
    RAISE NOTICE '✅ Timeline Events: %', v_count;

    SELECT COUNT(*) INTO v_count FROM followups;
    RAISE NOTICE '✅ Followups: %', v_count;

    SELECT COUNT(*) INTO v_count FROM schedules;
    RAISE NOTICE '✅ Schedules: %', v_count;

    SELECT COUNT(*) INTO v_count FROM email_templates;
    RAISE NOTICE '✅ Email Templates: %', v_count;

    SELECT COUNT(*) INTO v_count FROM notifications;
    RAISE NOTICE '✅ Notifications: %', v_count;

    RAISE NOTICE '';
    RAISE NOTICE '🎉 SETUP COMPLETO! Faça login com:';
    RAISE NOTICE '📧 admin@rhselect.com / Demo@123456';
    RAISE NOTICE '📧 ana.costa@rhselect.com / Demo@123456';
    RAISE NOTICE '📧 carlos.silva@rhselect.com / Demo@123456';
    RAISE NOTICE '📧 fernanda@rhselect.com / Demo@123456';
    RAISE NOTICE '📧 roberto@rhselect.com / Demo@123456';
    RAISE NOTICE '📧 juliana@rhselect.com / Demo@123456';
END $$;
