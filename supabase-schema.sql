-- ============================================================
-- RH SELECT - ATS Platform
-- Schema SQL Completo para Supabase
-- ============================================================
-- 
-- NOTA SOBRE UUIDs: Todos os UUIDs usam apenas caracteres
-- hexadecimais válidos (0-9, a-f). Mapeamento de prefixos:
--   c = companies
--   e = employees/users (profiles)
--   a = areas
--   5 = statuses  (s→5)
--   d = templates (t→d)
--   b = jobs
--   f = forms
-- ============================================================

-- ============================================================
-- 0. EXTENSÕES
-- ============================================================
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================
-- 1. TABELAS PRINCIPAIS
-- ============================================================

-- EMPRESAS (Multi-tenant)
CREATE TABLE companies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(100) UNIQUE NOT NULL,
    logo_url TEXT,
    primary_color VARCHAR(7) DEFAULT '#6366F1',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- PERFIS DE USUÁRIO (extensão do auth.users do Supabase)
CREATE TABLE profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    company_id UUID NOT NULL REFERENCES companies(id),
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone VARCHAR(20),
    role VARCHAR(50) NOT NULL CHECK (role IN ('master', 'rh', 'gestor_area', 'recepcao')),
    avatar_url TEXT,
    is_active BOOLEAN DEFAULT true,
    last_login TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- ÁREAS / SETORES
CREATE TABLE areas (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id),
    name VARCHAR(255) NOT NULL,
    description TEXT,
    responsible_id UUID REFERENCES profiles(id),
    email VARCHAR(255),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- VÍNCULO USUÁRIO-ÁREA (many-to-many)
CREATE TABLE user_areas (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    area_id UUID NOT NULL REFERENCES areas(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(user_id, area_id)
);

-- STATUS DE CANDIDATURA (customizáveis por empresa)
CREATE TABLE statuses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id),
    name VARCHAR(100) NOT NULL,
    color VARCHAR(7) NOT NULL,
    order_index INT NOT NULL,
    is_visible_to_candidate BOOLEAN DEFAULT false,
    notify_candidate BOOLEAN DEFAULT false,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- FORMULÁRIOS CUSTOMIZÁVEIS
CREATE TABLE custom_forms (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id),
    name VARCHAR(255) NOT NULL,
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    created_by UUID REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- CAMPOS DOS FORMULÁRIOS
CREATE TABLE form_fields (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    form_id UUID NOT NULL REFERENCES custom_forms(id) ON DELETE CASCADE,
    field_type VARCHAR(50) NOT NULL CHECK (field_type IN ('text','textarea','email','phone','cpf','date','radio','checkbox','dropdown','file','scale')),
    label VARCHAR(255) NOT NULL,
    placeholder VARCHAR(255),
    is_required BOOLEAN DEFAULT false,
    order_index INT NOT NULL,
    options JSONB,
    validation_rules JSONB,
    help_text TEXT,
    section VARCHAR(255),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- VAGAS
CREATE TABLE jobs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id),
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
    opened_at DATE,
    closed_at DATE,
    created_by UUID REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,
    UNIQUE(company_id, slug)
);

-- CANDIDATOS
CREATE TABLE candidates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id),
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone VARCHAR(20),
    cpf VARCHAR(14),
    birth_date DATE,
    address TEXT,
    cv_url TEXT,
    linkedin_url TEXT,
    source VARCHAR(50) CHECK (source IN ('link_publico', 'banco_talentos', 'manual')),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,
    UNIQUE(company_id, email)
);

-- SUBMISSÕES DE FORMULÁRIO
CREATE TABLE form_submissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    form_id UUID NOT NULL REFERENCES custom_forms(id),
    candidate_id UUID REFERENCES candidates(id),
    data JSONB NOT NULL DEFAULT '{}',
    submitted_at TIMESTAMPTZ DEFAULT NOW()
);

-- CANDIDATURAS
CREATE TABLE applications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    candidate_id UUID NOT NULL REFERENCES candidates(id),
    job_id UUID REFERENCES jobs(id),
    area_id UUID REFERENCES areas(id),
    status_id UUID NOT NULL REFERENCES statuses(id),
    rating INT CHECK (rating >= 1 AND rating <= 5),
    form_submission_id UUID REFERENCES form_submissions(id),
    assigned_to UUID REFERENCES profiles(id),
    company_id UUID NOT NULL REFERENCES companies(id),
    applied_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,
    UNIQUE(candidate_id, job_id)
);

-- TIMELINE DE EVENTOS
CREATE TABLE timeline_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    application_id UUID NOT NULL REFERENCES applications(id) ON DELETE CASCADE,
    event_type VARCHAR(50) NOT NULL CHECK (event_type IN ('status_change','email_sent','followup','schedule','note','created')),
    title VARCHAR(255) NOT NULL,
    description TEXT,
    metadata JSONB,
    created_by UUID REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- FOLLOW-UPS
CREATE TABLE followups (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    application_id UUID NOT NULL REFERENCES applications(id) ON DELETE CASCADE,
    type VARCHAR(50) CHECK (type IN ('observacao','ligacao','email','entrevista')),
    content TEXT NOT NULL,
    is_private BOOLEAN DEFAULT false,
    attachments JSONB,
    tags TEXT[],
    created_by UUID NOT NULL REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- AGENDAMENTOS
CREATE TABLE schedules (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    application_id UUID NOT NULL REFERENCES applications(id),
    type VARCHAR(50) NOT NULL CHECK (type IN ('entrevista','dinamica','teste','presencial')),
    scheduled_at TIMESTAMPTZ NOT NULL,
    duration_minutes INT DEFAULT 60,
    location TEXT,
    interviewers UUID[],
    notes TEXT,
    status VARCHAR(50) DEFAULT 'pending' CHECK (status IN ('pending','confirmed','cancelled','completed')),
    checkin_at TIMESTAMPTZ,
    checkout_at TIMESTAMPTZ,
    confirmation_token VARCHAR(255),
    created_by UUID NOT NULL REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- TEMPLATES DE EMAIL
CREATE TABLE email_templates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id),
    name VARCHAR(255) NOT NULL,
    subject VARCHAR(255) NOT NULL,
    body TEXT NOT NULL,
    type VARCHAR(50) CHECK (type IN ('confirmacao','agendamento','aprovacao','reprovacao')),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- NOTIFICAÇÕES
CREATE TABLE notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    company_id UUID NOT NULL REFERENCES companies(id),
    title VARCHAR(255) NOT NULL,
    message TEXT,
    type VARCHAR(50),
    link TEXT,
    is_read BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- 2. ÍNDICES
-- ============================================================
CREATE INDEX idx_profiles_company ON profiles(company_id);
CREATE INDEX idx_profiles_role ON profiles(role);
CREATE INDEX idx_profiles_email ON profiles(email);
CREATE INDEX idx_areas_company ON areas(company_id);
CREATE INDEX idx_user_areas_user ON user_areas(user_id);
CREATE INDEX idx_user_areas_area ON user_areas(area_id);
CREATE INDEX idx_jobs_company ON jobs(company_id);
CREATE INDEX idx_jobs_area ON jobs(area_id);
CREATE INDEX idx_jobs_status ON jobs(status);
CREATE INDEX idx_jobs_slug ON jobs(company_id, slug);
CREATE INDEX idx_candidates_company ON candidates(company_id);
CREATE INDEX idx_candidates_email ON candidates(company_id, email);
CREATE INDEX idx_applications_candidate ON applications(candidate_id);
CREATE INDEX idx_applications_job ON applications(job_id);
CREATE INDEX idx_applications_status ON applications(status_id);
CREATE INDEX idx_applications_area ON applications(area_id);
CREATE INDEX idx_applications_company ON applications(company_id);
CREATE INDEX idx_timeline_application ON timeline_events(application_id);
CREATE INDEX idx_followups_application ON followups(application_id);
CREATE INDEX idx_schedules_date ON schedules(scheduled_at);
CREATE INDEX idx_schedules_application ON schedules(application_id);
CREATE INDEX idx_form_fields_form ON form_fields(form_id);
CREATE INDEX idx_notifications_user ON notifications(user_id);
CREATE INDEX idx_statuses_company ON statuses(company_id);

-- ============================================================
-- 3. TRIGGER: updated_at AUTOMÁTICO
-- ============================================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_companies_updated_at BEFORE UPDATE ON companies FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON profiles FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_areas_updated_at BEFORE UPDATE ON areas FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_statuses_updated_at BEFORE UPDATE ON statuses FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_jobs_updated_at BEFORE UPDATE ON jobs FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_candidates_updated_at BEFORE UPDATE ON candidates FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_applications_updated_at BEFORE UPDATE ON applications FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_custom_forms_updated_at BEFORE UPDATE ON custom_forms FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_followups_updated_at BEFORE UPDATE ON followups FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_schedules_updated_at BEFORE UPDATE ON schedules FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_email_templates_updated_at BEFORE UPDATE ON email_templates FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 4. TRIGGER: Criar profile ao criar usuário no auth
-- ============================================================
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO profiles (id, company_id, name, email, role)
    VALUES (
        NEW.id,
        COALESCE(
            (NEW.raw_user_meta_data->>'company_id')::UUID,
            (SELECT id FROM companies LIMIT 1)
        ),
        COALESCE(NEW.raw_user_meta_data->>'name', split_part(NEW.email, '@', 1)),
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'role', 'rh')
    );
    RETURN NEW;
END;
$$ language 'plpgsql' SECURITY DEFINER;

CREATE OR REPLACE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION handle_new_user();

-- ============================================================
-- 5. ROW LEVEL SECURITY (RLS)
-- ============================================================

-- Habilitar RLS em todas as tabelas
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

-- Função auxiliar: pegar company_id do usuário logado
CREATE OR REPLACE FUNCTION get_user_company_id()
RETURNS UUID AS $$
    SELECT company_id FROM profiles WHERE id = auth.uid();
$$ language 'sql' SECURITY DEFINER STABLE;

-- Função auxiliar: pegar role do usuário logado
CREATE OR REPLACE FUNCTION get_user_role()
RETURNS TEXT AS $$
    SELECT role FROM profiles WHERE id = auth.uid();
$$ language 'sql' SECURITY DEFINER STABLE;

-- COMPANIES: usuários autenticados veem a sua empresa
CREATE POLICY "companies_select" ON companies FOR SELECT TO authenticated
    USING (id = get_user_company_id());

CREATE POLICY "companies_update" ON companies FOR UPDATE TO authenticated
    USING (id = get_user_company_id() AND get_user_role() = 'master');

-- PROFILES: usuários da mesma empresa
CREATE POLICY "profiles_select" ON profiles FOR SELECT TO authenticated
    USING (company_id = get_user_company_id());

CREATE POLICY "profiles_insert" ON profiles FOR INSERT TO authenticated
    WITH CHECK (company_id = get_user_company_id() AND get_user_role() IN ('master'));

CREATE POLICY "profiles_update" ON profiles FOR UPDATE TO authenticated
    USING (company_id = get_user_company_id() AND (id = auth.uid() OR get_user_role() = 'master'));

-- AREAS: usuários da mesma empresa
CREATE POLICY "areas_select" ON areas FOR SELECT TO authenticated
    USING (company_id = get_user_company_id() AND deleted_at IS NULL);

CREATE POLICY "areas_insert" ON areas FOR INSERT TO authenticated
    WITH CHECK (company_id = get_user_company_id() AND get_user_role() IN ('master', 'rh'));

CREATE POLICY "areas_update" ON areas FOR UPDATE TO authenticated
    USING (company_id = get_user_company_id() AND get_user_role() IN ('master', 'rh'));

CREATE POLICY "areas_delete" ON areas FOR DELETE TO authenticated
    USING (company_id = get_user_company_id() AND get_user_role() = 'master');

-- USER_AREAS
CREATE POLICY "user_areas_select" ON user_areas FOR SELECT TO authenticated
    USING (EXISTS (SELECT 1 FROM profiles WHERE profiles.id = user_areas.user_id AND profiles.company_id = get_user_company_id()));

CREATE POLICY "user_areas_insert" ON user_areas FOR INSERT TO authenticated
    WITH CHECK (EXISTS (SELECT 1 FROM profiles WHERE profiles.id = user_areas.user_id AND profiles.company_id = get_user_company_id()) AND get_user_role() IN ('master', 'rh'));

CREATE POLICY "user_areas_delete" ON user_areas FOR DELETE TO authenticated
    USING (EXISTS (SELECT 1 FROM profiles WHERE profiles.id = user_areas.user_id AND profiles.company_id = get_user_company_id()) AND get_user_role() IN ('master', 'rh'));

-- STATUSES: leitura para todos da empresa, edição para master/rh
CREATE POLICY "statuses_select" ON statuses FOR SELECT TO authenticated
    USING (company_id = get_user_company_id() AND deleted_at IS NULL);

CREATE POLICY "statuses_insert" ON statuses FOR INSERT TO authenticated
    WITH CHECK (company_id = get_user_company_id() AND get_user_role() IN ('master', 'rh'));

CREATE POLICY "statuses_update" ON statuses FOR UPDATE TO authenticated
    USING (company_id = get_user_company_id() AND get_user_role() IN ('master', 'rh'));

-- Statuses visíveis para formulários públicos (anon)
CREATE POLICY "statuses_select_anon" ON statuses FOR SELECT TO anon
    USING (is_active = true AND deleted_at IS NULL);

-- JOBS: leitura para todos autenticados, CRUD para master/rh
CREATE POLICY "jobs_select" ON jobs FOR SELECT TO authenticated
    USING (company_id = get_user_company_id() AND deleted_at IS NULL);

CREATE POLICY "jobs_insert" ON jobs FOR INSERT TO authenticated
    WITH CHECK (company_id = get_user_company_id() AND get_user_role() IN ('master', 'rh'));

CREATE POLICY "jobs_update" ON jobs FOR UPDATE TO authenticated
    USING (company_id = get_user_company_id() AND get_user_role() IN ('master', 'rh'));

-- JOBS: acesso público para links de vagas (anon)
CREATE POLICY "jobs_public_select" ON jobs FOR SELECT TO anon
    USING (status = 'open' AND deleted_at IS NULL);

-- CANDIDATES
CREATE POLICY "candidates_select" ON candidates FOR SELECT TO authenticated
    USING (company_id = get_user_company_id() AND deleted_at IS NULL);

CREATE POLICY "candidates_insert_auth" ON candidates FOR INSERT TO authenticated
    WITH CHECK (company_id = get_user_company_id());

CREATE POLICY "candidates_update" ON candidates FOR UPDATE TO authenticated
    USING (company_id = get_user_company_id());

-- Candidatos podem se auto-cadastrar via formulário público
CREATE POLICY "candidates_insert_anon" ON candidates FOR INSERT TO anon
    WITH CHECK (true);

-- APPLICATIONS
CREATE POLICY "applications_select" ON applications FOR SELECT TO authenticated
    USING (company_id = get_user_company_id() AND deleted_at IS NULL);

CREATE POLICY "applications_insert_auth" ON applications FOR INSERT TO authenticated
    WITH CHECK (company_id = get_user_company_id());

CREATE POLICY "applications_update" ON applications FOR UPDATE TO authenticated
    USING (company_id = get_user_company_id());

CREATE POLICY "applications_insert_anon" ON applications FOR INSERT TO anon
    WITH CHECK (true);

-- TIMELINE EVENTS
CREATE POLICY "timeline_select" ON timeline_events FOR SELECT TO authenticated
    USING (EXISTS (
        SELECT 1 FROM applications a
        WHERE a.id = timeline_events.application_id
        AND a.company_id = get_user_company_id()
    ));

CREATE POLICY "timeline_insert" ON timeline_events FOR INSERT TO authenticated
    WITH CHECK (EXISTS (
        SELECT 1 FROM applications a
        WHERE a.id = timeline_events.application_id
        AND a.company_id = get_user_company_id()
    ));

CREATE POLICY "timeline_insert_anon" ON timeline_events FOR INSERT TO anon
    WITH CHECK (true);

-- FOLLOWUPS
CREATE POLICY "followups_select" ON followups FOR SELECT TO authenticated
    USING (EXISTS (
        SELECT 1 FROM applications a
        WHERE a.id = followups.application_id
        AND a.company_id = get_user_company_id()
    ) AND deleted_at IS NULL);

CREATE POLICY "followups_insert" ON followups FOR INSERT TO authenticated
    WITH CHECK (EXISTS (
        SELECT 1 FROM applications a
        WHERE a.id = followups.application_id
        AND a.company_id = get_user_company_id()
    ));

CREATE POLICY "followups_update" ON followups FOR UPDATE TO authenticated
    USING (created_by = auth.uid());

-- SCHEDULES
CREATE POLICY "schedules_select" ON schedules FOR SELECT TO authenticated
    USING (EXISTS (
        SELECT 1 FROM applications a
        WHERE a.id = schedules.application_id
        AND a.company_id = get_user_company_id()
    ) AND deleted_at IS NULL);

CREATE POLICY "schedules_insert" ON schedules FOR INSERT TO authenticated
    WITH CHECK (EXISTS (
        SELECT 1 FROM applications a
        WHERE a.id = schedules.application_id
        AND a.company_id = get_user_company_id()
    ));

CREATE POLICY "schedules_update" ON schedules FOR UPDATE TO authenticated
    USING (EXISTS (
        SELECT 1 FROM applications a
        WHERE a.id = schedules.application_id
        AND a.company_id = get_user_company_id()
    ));

-- CUSTOM FORMS
CREATE POLICY "forms_select" ON custom_forms FOR SELECT TO authenticated
    USING (company_id = get_user_company_id() AND deleted_at IS NULL);

CREATE POLICY "forms_insert" ON custom_forms FOR INSERT TO authenticated
    WITH CHECK (company_id = get_user_company_id() AND get_user_role() IN ('master', 'rh'));

CREATE POLICY "forms_update" ON custom_forms FOR UPDATE TO authenticated
    USING (company_id = get_user_company_id() AND get_user_role() IN ('master', 'rh'));

CREATE POLICY "forms_select_anon" ON custom_forms FOR SELECT TO anon
    USING (is_active = true AND deleted_at IS NULL);

-- FORM FIELDS
CREATE POLICY "form_fields_select" ON form_fields FOR SELECT TO authenticated
    USING (EXISTS (
        SELECT 1 FROM custom_forms f
        WHERE f.id = form_fields.form_id
        AND f.company_id = get_user_company_id()
    ));

CREATE POLICY "form_fields_insert" ON form_fields FOR INSERT TO authenticated
    WITH CHECK (EXISTS (
        SELECT 1 FROM custom_forms f
        WHERE f.id = form_fields.form_id
        AND f.company_id = get_user_company_id()
        AND get_user_role() IN ('master', 'rh')
    ));

CREATE POLICY "form_fields_update" ON form_fields FOR UPDATE TO authenticated
    USING (EXISTS (
        SELECT 1 FROM custom_forms f
        WHERE f.id = form_fields.form_id
        AND f.company_id = get_user_company_id()
        AND get_user_role() IN ('master', 'rh')
    ));

CREATE POLICY "form_fields_delete" ON form_fields FOR DELETE TO authenticated
    USING (EXISTS (
        SELECT 1 FROM custom_forms f
        WHERE f.id = form_fields.form_id
        AND f.company_id = get_user_company_id()
        AND get_user_role() IN ('master', 'rh')
    ));

CREATE POLICY "form_fields_select_anon" ON form_fields FOR SELECT TO anon
    USING (EXISTS (
        SELECT 1 FROM custom_forms f
        WHERE f.id = form_fields.form_id
        AND f.is_active = true
    ));

-- FORM SUBMISSIONS
CREATE POLICY "form_submissions_select" ON form_submissions FOR SELECT TO authenticated
    USING (EXISTS (
        SELECT 1 FROM custom_forms f
        WHERE f.id = form_submissions.form_id
        AND f.company_id = get_user_company_id()
    ));

CREATE POLICY "form_submissions_insert_anon" ON form_submissions FOR INSERT TO anon
    WITH CHECK (true);

CREATE POLICY "form_submissions_insert_auth" ON form_submissions FOR INSERT TO authenticated
    WITH CHECK (true);

-- EMAIL TEMPLATES
CREATE POLICY "email_templates_select" ON email_templates FOR SELECT TO authenticated
    USING (company_id = get_user_company_id() AND deleted_at IS NULL);

CREATE POLICY "email_templates_insert" ON email_templates FOR INSERT TO authenticated
    WITH CHECK (company_id = get_user_company_id() AND get_user_role() IN ('master', 'rh'));

CREATE POLICY "email_templates_update" ON email_templates FOR UPDATE TO authenticated
    USING (company_id = get_user_company_id() AND get_user_role() IN ('master', 'rh'));

-- NOTIFICATIONS
CREATE POLICY "notifications_select" ON notifications FOR SELECT TO authenticated
    USING (user_id = auth.uid());

CREATE POLICY "notifications_insert" ON notifications FOR INSERT TO authenticated
    WITH CHECK (company_id = get_user_company_id());

CREATE POLICY "notifications_update" ON notifications FOR UPDATE TO authenticated
    USING (user_id = auth.uid());

-- ============================================================
-- 6. SEED DATA
-- ============================================================

-- Empresa demo
INSERT INTO companies (id, name, slug, primary_color) VALUES
    ('c0000000-0000-0000-0000-000000000001', 'RH Select Demo', 'rhselect-demo', '#6366F1')
ON CONFLICT (id) DO NOTHING;

-- Status padrão (usando prefixo 5 que é hex válido)
INSERT INTO statuses (id, company_id, name, color, order_index, is_visible_to_candidate, notify_candidate) VALUES
    ('50000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'Novo', '#3B82F6', 1, true, false),
    ('50000000-0000-0000-0000-000000000002', 'c0000000-0000-0000-0000-000000000001', 'Em Análise', '#F59E0B', 2, true, false),
    ('50000000-0000-0000-0000-000000000003', 'c0000000-0000-0000-0000-000000000001', 'Pré-Selecionado', '#8B5CF6', 3, false, false),
    ('50000000-0000-0000-0000-000000000004', 'c0000000-0000-0000-0000-000000000001', 'Agendado', '#06B6D4', 4, true, true),
    ('50000000-0000-0000-0000-000000000005', 'c0000000-0000-0000-0000-000000000001', 'Entrevistado', '#EC4899', 5, false, false),
    ('50000000-0000-0000-0000-000000000006', 'c0000000-0000-0000-0000-000000000001', 'Aprovado', '#10B981', 6, true, true),
    ('50000000-0000-0000-0000-000000000007', 'c0000000-0000-0000-0000-000000000001', 'Reprovado', '#EF4444', 7, true, true),
    ('50000000-0000-0000-0000-000000000008', 'c0000000-0000-0000-0000-000000000001', 'Contratado', '#059669', 8, true, true),
    ('50000000-0000-0000-0000-000000000009', 'c0000000-0000-0000-0000-000000000001', 'Banco de Talentos', '#6B7280', 9, false, false)
ON CONFLICT (id) DO NOTHING;

-- Templates de email padrão (usando prefixo d que é hex válido)
INSERT INTO email_templates (id, company_id, name, subject, body, type) VALUES
    ('d0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'Confirmação de Candidatura', 'Recebemos sua candidatura - {{vaga}}', 'Olá {{nome_candidato}},\n\nAgradecemos por se candidatar à vaga de {{vaga}} em {{empresa}}.\n\nSua candidatura foi recebida com sucesso e será analisada por nossa equipe.\n\nAtenciosamente,\nEquipe de RH', 'confirmacao'),
    ('d0000000-0000-0000-0000-000000000002', 'c0000000-0000-0000-0000-000000000001', 'Agendamento de Entrevista', 'Entrevista agendada - {{vaga}}', 'Olá {{nome_candidato}},\n\nGostaríamos de convidá-lo(a) para uma entrevista referente à vaga de {{vaga}}.\n\nData: {{data_entrevista}}\nHorário: {{hora_entrevista}}\nLocal: {{local}}\n\nPor favor, confirme sua presença respondendo este email.\n\nAtenciosamente,\nEquipe de RH - {{empresa}}', 'agendamento'),
    ('d0000000-0000-0000-0000-000000000003', 'c0000000-0000-0000-0000-000000000001', 'Aprovação', 'Parabéns! Você foi aprovado(a) - {{vaga}}', 'Olá {{nome_candidato}},\n\nTemos o prazer de informar que você foi aprovado(a) no processo seletivo para a vaga de {{vaga}}.\n\nEntraremos em contato em breve com os próximos passos.\n\nParabéns!\nEquipe de RH - {{empresa}}', 'aprovacao'),
    ('d0000000-0000-0000-0000-000000000004', 'c0000000-0000-0000-0000-000000000001', 'Reprovação', 'Retorno do processo seletivo - {{vaga}}', 'Olá {{nome_candidato}},\n\nAgradecemos seu interesse na vaga de {{vaga}} em {{empresa}}.\n\nInfelizmente, neste momento optamos por seguir com outros candidatos cujo perfil está mais alinhado às necessidades atuais.\n\nSeu currículo permanece em nosso banco de talentos.\n\nDesejamos sucesso em sua carreira!\nEquipe de RH', 'reprovacao')
ON CONFLICT (id) DO NOTHING;

-- ============================================================
-- NOTA: Usuários devem ser criados com supabase-create-users.sql
-- que insere tanto em auth.users quanto em profiles
-- ============================================================
