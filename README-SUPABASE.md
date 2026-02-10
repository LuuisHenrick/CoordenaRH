# RH Select — Guia de Integração com Supabase

## 🏗️ Arquitetura

O projeto funciona em **dois modos**:

### Modo Mock (Padrão)
- Quando as variáveis `VITE_SUPABASE_URL` e `VITE_SUPABASE_ANON_KEY` **não estão definidas**
- Usa dados em memória (seed data no Zustand)
- Login aceita qualquer senha
- Dados são perdidos ao recarregar a página
- ✅ Ideal para desenvolvimento e demonstração

### Modo Supabase (Produção)
- Quando as variáveis de ambiente estão configuradas
- Autenticação real via Supabase Auth
- Dados persistidos no PostgreSQL
- Upload de arquivos via Supabase Storage
- RLS (Row Level Security) para segurança multi-tenant

---

## 🚀 Setup do Supabase

### 1. Criar Projeto no Supabase
1. Acesse [supabase.com](https://supabase.com) e crie um projeto
2. Anote a **URL** e a **Anon Key** do projeto

### 2. Configurar Variáveis de Ambiente
Crie um arquivo `.env` na raiz do projeto:
```env
VITE_SUPABASE_URL=https://seu-projeto.supabase.co
VITE_SUPABASE_ANON_KEY=eyJ...sua_anon_key
```

### 3. Executar o Schema SQL
1. Acesse o SQL Editor do Supabase Dashboard
2. Cole o conteúdo do arquivo `supabase-schema.sql`
3. Execute

Isso irá criar:
- ✅ Todas as tabelas com tipos corretos
- ✅ Relacionamentos (Foreign Keys)
- ✅ Índices para performance
- ✅ Trigger para `updated_at` automático
- ✅ Trigger para criar `profiles` automaticamente
- ✅ Políticas RLS em todas as tabelas
- ✅ Dados seed (empresa, status, templates de email)

### 4. Criar Storage Buckets
No Supabase Dashboard > Storage:

1. **curriculos** (privado) — para PDFs de currículos
2. **avatars** (público) — para fotos de perfil
3. **anexos** (privado) — para anexos gerais

### 5. Criar Usuários de Demonstração
No Supabase Dashboard > Authentication > Users > Add User:

| Email | Senha | Metadata (raw_user_meta_data) |
|-------|-------|------|
| admin@rhselect.com | demo123 | `{"name":"Admin Master","role":"master","company_id":"c0000000-0000-0000-0000-000000000001"}` |
| ana.costa@rhselect.com | demo123 | `{"name":"Ana Paula Costa","role":"rh","company_id":"c0000000-0000-0000-0000-000000000001"}` |
| carlos.silva@rhselect.com | demo123 | `{"name":"Carlos Eduardo Silva","role":"gestor_area","company_id":"c0000000-0000-0000-0000-000000000001"}` |
| fernanda@rhselect.com | demo123 | `{"name":"Fernanda Oliveira","role":"gestor_area","company_id":"c0000000-0000-0000-0000-000000000001"}` |
| roberto@rhselect.com | demo123 | `{"name":"Roberto Almeida","role":"gestor_area","company_id":"c0000000-0000-0000-0000-000000000001"}` |
| juliana@rhselect.com | demo123 | `{"name":"Juliana Martins","role":"recepcao","company_id":"c0000000-0000-0000-0000-000000000001"}` |

> O trigger `handle_new_user` criará automaticamente os profiles na tabela `profiles`.

### 6. Configurar Áreas e Vincular Usuários
Após criar os usuários, execute no SQL Editor:

```sql
-- Inserir áreas
INSERT INTO areas (id, company_id, name, description, email, is_active) VALUES
  (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 'Tecnologia', 'Departamento de TI', 'tech@empresa.com', true),
  (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 'Comercial', 'Vendas e Relacionamento', 'comercial@empresa.com', true),
  (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 'Educação', 'Departamento Pedagógico', null, true),
  (gen_random_uuid(), 'c0000000-0000-0000-0000-000000000001', 'Administrativo', 'Gestão Administrativa', null, true);

-- Vincular gestores às áreas (ajuste os UUIDs conforme necessário)
-- INSERT INTO user_areas (user_id, area_id) VALUES ('uuid-do-carlos', 'uuid-da-area-tech');
```

---

## 📁 Estrutura de Arquivos

```
src/
├── lib/
│   ├── supabase.ts      # Cliente Supabase (ou null se não configurado)
│   └── storage.ts       # Upload/download de arquivos
├── hooks/
│   └── useAuth.ts       # Hook para sincronizar auth state
├── store/
│   └── index.ts         # Zustand store (mock + Supabase)
├── types/
│   └── index.ts         # TypeScript types
├── pages/
│   ├── LoginPage.tsx     # Login com suporte a ambos modos
│   └── ...
└── App.tsx               # Usa useAuth() para inicializar
```

---

## 🔒 Políticas RLS

Todas as tabelas possuem RLS habilitado. As políticas seguem o princípio:

1. **Isolamento por empresa** (`company_id`) — multi-tenant
2. **Permissões por role** — master pode tudo, rh gerencia, gestor vê sua área
3. **Acesso público** — candidatos podem enviar formulários (anon)

### Funções auxiliares:
- `get_user_company_id()` — retorna o `company_id` do usuário logado
- `get_user_role()` — retorna o `role` do usuário logado

---

## 🔄 Fluxo de Dados

### Login (Supabase mode)
1. `LoginPage` chama `store.login(email, password)`
2. Store chama `supabase.auth.signInWithPassword()`
3. Auth listener (`useAuth`) detecta `SIGNED_IN`
4. Chama `setSupabaseUser()` que busca o profile
5. `fetchAllData()` carrega todos os dados da empresa
6. UI renderiza com dados reais

### Operações CRUD (Optimistic)
1. UI chama `store.updateJob(id, data)` (por exemplo)
2. Store atualiza local **imediatamente** (optimistic)
3. Se Supabase configurado, faz chamada async ao banco
4. Se falhar, log no console (para MVP; em produção seria rollback)

---

## 📋 Checklist de Deploy

```
□ Projeto Supabase criado
□ .env configurado com URL e Anon Key
□ Schema SQL executado
□ 3 storage buckets criados
□ Usuários demo criados via Dashboard
□ Áreas inseridas no banco
□ Usuários vinculados às áreas
□ Testado login com email/senha
□ Testado formulário público de candidatura
□ .env adicionado ao .gitignore
```
