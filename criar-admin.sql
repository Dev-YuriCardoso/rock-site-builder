-- ============================================================
-- SCRIPT PARA CRIAR USUÁRIO ADMINISTRADOR
-- Projeto: Rock Site Builder
-- Login: admin@159 | Senha: Yuno@789
-- ============================================================

DO $$
DECLARE
  new_id uuid := gen_random_uuid();
  inst_id uuid := gen_random_uuid();
BEGIN
  -- 1. Cria o usuário na tabela de autenticação do Supabase
  INSERT INTO auth.users (
    instance_id, id, aud, role, email, encrypted_password,
    email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
    created_at, updated_at
  ) VALUES (
    inst_id, new_id, 'authenticated', 'authenticated',
    'admin@159', crypt('Yuno@789', gen_salt('bf')),
    now(), '{"provider":"email","providers":["email"]}',
    '{"username":"admin159","user_type":"banda","accepted_terms":true}', now(), now()
  );

  -- 2. Cria a identidade de email (necessário para login com senha)
  INSERT INTO auth.identities (id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at)
  VALUES (gen_random_uuid(), new_id,
    json_build_object('sub', new_id::text, 'email', 'admin@159', 'email_verified', true)::jsonb,
    'email', new_id::text, now(), now(), now());

  -- 3. Atribui o papel de administrador
  INSERT INTO public.user_roles (user_id, role) VALUES (new_id, 'admin');
END $$;

-- Verificação: deve retornar o admin criado
SELECT u.email, u.email_confirmed_at IS NOT NULL AS email_confirmado, r.role, p.username
FROM auth.users u
JOIN public.user_roles r ON r.user_id = u.id
JOIN public.profiles p ON p.id = u.id
WHERE u.email = 'admin@159';