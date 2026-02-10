-- ============================================================
-- RH SELECT - CRIAR USUÁRIOS DE DEMONSTRAÇÃO
-- ============================================================
-- 
-- ⚠️  EXECUTE ESTE SCRIPT NO SUPABASE SQL EDITOR
--     Dashboard > SQL Editor > New Query > Colar e executar
--
-- Este script:
-- 1. Cria 6 usuários no auth.users com email confirmado
-- 2. Cria os profiles correspondentes
-- 3. Cria as áreas e vínculos
--
-- TODOS os usuários terão a senha: Demo@123456
-- ============================================================

-- ============================================================
-- PASSO 1: Garantir que a empresa existe
-- ============================================================
INSERT INTO companies (id, name, slug, primary_color) 
VALUES ('c0000000-0000-0000-0000-000000000001', 'RH Select Demo', 'rhselect-demo', '#6366F1')
ON CONFLICT (id) DO NOTHING;

-- ============================================================
-- PASSO 2: Limpar usuários existentes (se re-executando)
-- ============================================================
DELETE FROM auth.identities WHERE provider_id IN (
    'admin@rhselect.com',
    'ana.costa@rhselect.com', 
    'carlos.silva@rhselect.com',
    'fernanda@rhselect.com',
    'roberto@rhselect.com',
    'juliana@rhselect.com'
);

DELETE FROM auth.users WHERE email IN (
    'admin@rhselect.com',
    'ana.costa@rhselect.com', 
    'carlos.silva@rhselect.com',
    'fernanda@rhselect.com',
    'roberto@rhselect.com',
    'juliana@rhselect.com'
);

DELETE FROM profiles WHERE email IN (
    'admin@rhselect.com',
    'ana.costa@rhselect.com', 
    'carlos.silva@rhselect.com',
    'fernanda@rhselect.com',
    'roberto@rhselect.com',
    'juliana@rhselect.com'
);

-- ============================================================
-- PASSO 3: Criar usuários no auth.users com email confirmado
-- ============================================================
-- NOTA: UUIDs devem conter apenas caracteres hexadecimais (0-9, a-f)
-- Usamos prefixo 'e' (de employee) em vez de 'u' que não é hex válido

DO $$
DECLARE
    v_user_id UUID;
BEGIN
    -- =============================================
    -- 1. Admin Master
    -- =============================================
    v_user_id := 'e0000000-0000-0000-0000-000000000001'::UUID;
    
    INSERT INTO auth.users (
        id, instance_id, aud, role, email, encrypted_password,
        email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
        created_at, updated_at, confirmation_token, recovery_token
    ) VALUES (
        v_user_id,
        '00000000-0000-0000-0000-000000000000',
        'authenticated', 'authenticated',
        'admin@rhselect.com',
        crypt('Demo@123456', gen_salt('bf')),
        NOW(),
        '{"provider":"email","providers":["email"]}',
        jsonb_build_object('name', 'Admin Master', 'role', 'master', 'company_id', 'c0000000-0000-0000-0000-000000000001'),
        NOW(), NOW(), '', ''
    );

    INSERT INTO auth.identities (
        id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
    ) VALUES (
        v_user_id, v_user_id, 'admin@rhselect.com',
        jsonb_build_object('sub', v_user_id::TEXT, 'email', 'admin@rhselect.com'),
        'email', NOW(), NOW(), NOW()
    );

    -- =============================================
    -- 2. Ana Paula Costa (Gestor RH)
    -- =============================================
    v_user_id := 'e0000000-0000-0000-0000-000000000002'::UUID;
    
    INSERT INTO auth.users (
        id, instance_id, aud, role, email, encrypted_password,
        email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
        created_at, updated_at, confirmation_token, recovery_token
    ) VALUES (
        v_user_id,
        '00000000-0000-0000-0000-000000000000',
        'authenticated', 'authenticated',
        'ana.costa@rhselect.com',
        crypt('Demo@123456', gen_salt('bf')),
        NOW(),
        '{"provider":"email","providers":["email"]}',
        jsonb_build_object('name', 'Ana Paula Costa', 'role', 'rh', 'company_id', 'c0000000-0000-0000-0000-000000000001'),
        NOW(), NOW(), '', ''
    );

    INSERT INTO auth.identities (
        id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
    ) VALUES (
        v_user_id, v_user_id, 'ana.costa@rhselect.com',
        jsonb_build_object('sub', v_user_id::TEXT, 'email', 'ana.costa@rhselect.com'),
        'email', NOW(), NOW(), NOW()
    );

    -- =============================================
    -- 3. Carlos Eduardo Silva (Gestor de Área - Tech)
    -- =============================================
    v_user_id := 'e0000000-0000-0000-0000-000000000003'::UUID;
    
    INSERT INTO auth.users (
        id, instance_id, aud, role, email, encrypted_password,
        email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
        created_at, updated_at, confirmation_token, recovery_token
    ) VALUES (
        v_user_id,
        '00000000-0000-0000-0000-000000000000',
        'authenticated', 'authenticated',
        'carlos.silva@rhselect.com',
        crypt('Demo@123456', gen_salt('bf')),
        NOW(),
        '{"provider":"email","providers":["email"]}',
        jsonb_build_object('name', 'Carlos Eduardo Silva', 'role', 'gestor_area', 'company_id', 'c0000000-0000-0000-0000-000000000001'),
        NOW(), NOW(), '', ''
    );

    INSERT INTO auth.identities (
        id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
    ) VALUES (
        v_user_id, v_user_id, 'carlos.silva@rhselect.com',
        jsonb_build_object('sub', v_user_id::TEXT, 'email', 'carlos.silva@rhselect.com'),
        'email', NOW(), NOW(), NOW()
    );

    -- =============================================
    -- 4. Fernanda Oliveira (Gestor de Área - Comercial)
    -- =============================================
    v_user_id := 'e0000000-0000-0000-0000-000000000004'::UUID;
    
    INSERT INTO auth.users (
        id, instance_id, aud, role, email, encrypted_password,
        email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
        created_at, updated_at, confirmation_token, recovery_token
    ) VALUES (
        v_user_id,
        '00000000-0000-0000-0000-000000000000',
        'authenticated', 'authenticated',
        'fernanda@rhselect.com',
        crypt('Demo@123456', gen_salt('bf')),
        NOW(),
        '{"provider":"email","providers":["email"]}',
        jsonb_build_object('name', 'Fernanda Oliveira', 'role', 'gestor_area', 'company_id', 'c0000000-0000-0000-0000-000000000001'),
        NOW(), NOW(), '', ''
    );

    INSERT INTO auth.identities (
        id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
    ) VALUES (
        v_user_id, v_user_id, 'fernanda@rhselect.com',
        jsonb_build_object('sub', v_user_id::TEXT, 'email', 'fernanda@rhselect.com'),
        'email', NOW(), NOW(), NOW()
    );

    -- =============================================
    -- 5. Roberto Almeida (Gestor de Área - Educação)
    -- =============================================
    v_user_id := 'e0000000-0000-0000-0000-000000000005'::UUID;
    
    INSERT INTO auth.users (
        id, instance_id, aud, role, email, encrypted_password,
        email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
        created_at, updated_at, confirmation_token, recovery_token
    ) VALUES (
        v_user_id,
        '00000000-0000-0000-0000-000000000000',
        'authenticated', 'authenticated',
        'roberto@rhselect.com',
        crypt('Demo@123456', gen_salt('bf')),
        NOW(),
        '{"provider":"email","providers":["email"]}',
        jsonb_build_object('name', 'Roberto Almeida', 'role', 'gestor_area', 'company_id', 'c0000000-0000-0000-0000-000000000001'),
        NOW(), NOW(), '', ''
    );

    INSERT INTO auth.identities (
        id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
    ) VALUES (
        v_user_id, v_user_id, 'roberto@rhselect.com',
        jsonb_build_object('sub', v_user_id::TEXT, 'email', 'roberto@rhselect.com'),
        'email', NOW(), NOW(), NOW()
    );

    -- =============================================
    -- 6. Juliana Martins (Recepção)
    -- =============================================
    v_user_id := 'e0000000-0000-0000-0000-000000000006'::UUID;
    
    INSERT INTO auth.users (
        id, instance_id, aud, role, email, encrypted_password,
        email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
        created_at, updated_at, confirmation_token, recovery_token
    ) VALUES (
        v_user_id,
        '00000000-0000-0000-0000-000000000000',
        'authenticated', 'authenticated',
        'juliana@rhselect.com',
        crypt('Demo@123456', gen_salt('bf')),
        NOW(),
        '{"provider":"email","providers":["email"]}',
        jsonb_build_object('name', 'Juliana Martins', 'role', 'recepcao', 'company_id', 'c0000000-0000-0000-0000-000000000001'),
        NOW(), NOW(), '', ''
    );

    INSERT INTO auth.identities (
        id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
    ) VALUES (
        v_user_id, v_user_id, 'juliana@rhselect.com',
        jsonb_build_object('sub', v_user_id::TEXT, 'email', 'juliana@rhselect.com'),
        'email', NOW(), NOW(), NOW()
    );

    RAISE NOTICE '✅ 6 usuários criados no auth.users com sucesso!';
END $$;

-- ============================================================
-- PASSO 4: Criar profiles na tabela pública
-- ============================================================
INSERT INTO profiles (id, company_id, name, email, phone, role, is_active) VALUES
    ('e0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'Admin Master', 'admin@rhselect.com', '(11) 99999-0001', 'master', true),
    ('e0000000-0000-0000-0000-000000000002', 'c0000000-0000-0000-0000-000000000001', 'Ana Paula Costa', 'ana.costa@rhselect.com', '(11) 99999-0002', 'rh', true),
    ('e0000000-0000-0000-0000-000000000003', 'c0000000-0000-0000-0000-000000000001', 'Carlos Eduardo Silva', 'carlos.silva@rhselect.com', '(11) 99999-0003', 'gestor_area', true),
    ('e0000000-0000-0000-0000-000000000004', 'c0000000-0000-0000-0000-000000000001', 'Fernanda Oliveira', 'fernanda@rhselect.com', '(11) 99999-0004', 'gestor_area', true),
    ('e0000000-0000-0000-0000-000000000005', 'c0000000-0000-0000-0000-000000000001', 'Roberto Almeida', 'roberto@rhselect.com', '(11) 99999-0005', 'gestor_area', true),
    ('e0000000-0000-0000-0000-000000000006', 'c0000000-0000-0000-0000-000000000001', 'Juliana Martins', 'juliana@rhselect.com', '(11) 99999-0006', 'recepcao', true)
ON CONFLICT (id) DO UPDATE SET
    name = EXCLUDED.name,
    email = EXCLUDED.email,
    phone = EXCLUDED.phone,
    role = EXCLUDED.role,
    is_active = EXCLUDED.is_active;

-- ============================================================
-- PASSO 5: Criar áreas
-- ============================================================
INSERT INTO areas (id, company_id, name, description, responsible_id, email, is_active) VALUES
    ('a0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'Tecnologia', 'Departamento de TI e Desenvolvimento', 'e0000000-0000-0000-0000-000000000003', 'tech@empresa.com', true),
    ('a0000000-0000-0000-0000-000000000002', 'c0000000-0000-0000-0000-000000000001', 'Comercial', 'Vendas e Relacionamento', 'e0000000-0000-0000-0000-000000000004', 'comercial@empresa.com', true),
    ('a0000000-0000-0000-0000-000000000003', 'c0000000-0000-0000-0000-000000000001', 'Educação', 'Departamento Pedagógico', 'e0000000-0000-0000-0000-000000000005', NULL, true),
    ('a0000000-0000-0000-0000-000000000004', 'c0000000-0000-0000-0000-000000000001', 'Administrativo', 'Gestão Administrativa e Financeira', NULL, NULL, true)
ON CONFLICT (id) DO NOTHING;

-- ============================================================
-- PASSO 6: Vincular usuários às áreas
-- ============================================================
INSERT INTO user_areas (user_id, area_id) VALUES
    ('e0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001'),  -- Carlos -> Tech
    ('e0000000-0000-0000-0000-000000000004', 'a0000000-0000-0000-0000-000000000002'),  -- Fernanda -> Comercial
    ('e0000000-0000-0000-0000-000000000005', 'a0000000-0000-0000-0000-000000000003')   -- Roberto -> Educação
ON CONFLICT (user_id, area_id) DO NOTHING;

-- ============================================================
-- PASSO 7: Criar status padrão
-- ============================================================
INSERT INTO statuses (id, company_id, name, color, order_index, is_visible_to_candidate, notify_candidate, is_active) VALUES
    ('50000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'Novo', '#3B82F6', 1, false, false, true),
    ('50000000-0000-0000-0000-000000000002', 'c0000000-0000-0000-0000-000000000001', 'Em Análise', '#F59E0B', 2, true, false, true),
    ('50000000-0000-0000-0000-000000000003', 'c0000000-0000-0000-0000-000000000001', 'Pré-Selecionado', '#8B5CF6', 3, true, true, true),
    ('50000000-0000-0000-0000-000000000004', 'c0000000-0000-0000-0000-000000000001', 'Agendado', '#06B6D4', 4, true, true, true),
    ('50000000-0000-0000-0000-000000000005', 'c0000000-0000-0000-0000-000000000001', 'Entrevistado', '#6366F1', 5, true, false, true),
    ('50000000-0000-0000-0000-000000000006', 'c0000000-0000-0000-0000-000000000001', 'Aprovado', '#10B981', 6, true, true, true),
    ('50000000-0000-0000-0000-000000000007', 'c0000000-0000-0000-0000-000000000001', 'Reprovado', '#EF4444', 7, true, true, true),
    ('50000000-0000-0000-0000-000000000008', 'c0000000-0000-0000-0000-000000000001', 'Contratado', '#059669', 8, true, true, true),
    ('50000000-0000-0000-0000-000000000009', 'c0000000-0000-0000-0000-000000000001', 'Banco de Talentos', '#6B7280', 9, false, false, true)
ON CONFLICT (id) DO NOTHING;

-- ============================================================
-- VERIFICAÇÃO FINAL
-- ============================================================
DO $$
DECLARE
    auth_count INT;
    profile_count INT;
    area_count INT;
    status_count INT;
BEGIN
    SELECT COUNT(*) INTO auth_count FROM auth.users WHERE email LIKE '%@rhselect.com';
    SELECT COUNT(*) INTO profile_count FROM profiles WHERE company_id = 'c0000000-0000-0000-0000-000000000001';
    SELECT COUNT(*) INTO area_count FROM areas WHERE company_id = 'c0000000-0000-0000-0000-000000000001';
    SELECT COUNT(*) INTO status_count FROM statuses WHERE company_id = 'c0000000-0000-0000-0000-000000000001';
    
    RAISE NOTICE '';
    RAISE NOTICE '========================================';
    RAISE NOTICE '✅ SETUP COMPLETO!';
    RAISE NOTICE '========================================';
    RAISE NOTICE 'Auth users criados: %', auth_count;
    RAISE NOTICE 'Profiles criados: %', profile_count;
    RAISE NOTICE 'Áreas criadas: %', area_count;
    RAISE NOTICE 'Status criados: %', status_count;
    RAISE NOTICE '';
    RAISE NOTICE '📧 CREDENCIAIS DE ACESSO:';
    RAISE NOTICE '  admin@rhselect.com       / Demo@123456 (Master)';
    RAISE NOTICE '  ana.costa@rhselect.com   / Demo@123456 (RH)';
    RAISE NOTICE '  carlos.silva@rhselect.com/ Demo@123456 (Gestor Tech)';
    RAISE NOTICE '  fernanda@rhselect.com    / Demo@123456 (Gestor Comercial)';
    RAISE NOTICE '  roberto@rhselect.com     / Demo@123456 (Gestor Educação)';
    RAISE NOTICE '  juliana@rhselect.com     / Demo@123456 (Recepção)';
    RAISE NOTICE '========================================';
END $$;
