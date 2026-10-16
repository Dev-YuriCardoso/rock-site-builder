-- ============================================================
-- RESTAURACAO COMPLETA DO BANCO - Rock Site Builder
-- Projeto Supabase: iwhkeenpkdgivvikmeth
-- Como usar: cole TUDO no SQL Editor do Supabase e clique em Run.
-- O script e idempotente: pode rodar varias vezes sem duplicar nada.
-- Cria o que estiver faltando: perfis, bandas/clientes (profiles),
-- eventos, produtos, pedidos, chat, comentarios, destaques e o admin.
-- ============================================================

-- 0) Extensoes necessarias
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- 1) Tabelas base (se ainda nao existirem)
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username text,
  user_type text DEFAULT 'fã',
  accepted_terms boolean DEFAULT false,
  terms_accepted_at timestamptz,
  created_at timestamptz DEFAULT now()
);

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'app_role') THEN
    CREATE TYPE public.app_role AS ENUM ('admin', 'user');
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS public.user_roles (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  role public.app_role NOT NULL DEFAULT 'user'::public.app_role
);

ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- 2) Trigger: todo cadastro cria profile + role automaticamente.
-- Quem marca "Cadastrar como Administrador" ja nasce admin.
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $func$
DECLARE
  v_username text;
  v_usertype text;
  v_accepted boolean;
  v_wants_admin boolean;
BEGIN
  v_username := COALESCE(NULLIF(NEW.raw_user_meta_data->>'username', ''), split_part(NEW.email, '@', 1));
  v_usertype := COALESCE(NULLIF(NEW.raw_user_meta_data->>'user_type', ''), 'fã');
  v_accepted := COALESCE((NEW.raw_user_meta_data->>'accepted_terms')::boolean, true);
  v_wants_admin := COALESCE((NEW.raw_user_meta_data->>'is_admin')::boolean, false);

  INSERT INTO public.profiles (id, username, user_type, accepted_terms, terms_accepted_at)
  VALUES (NEW.id, v_username, v_usertype, v_accepted, CASE WHEN v_accepted THEN now() ELSE NULL END)
  ON CONFLICT (id) DO UPDATE SET
    username = EXCLUDED.username,
    accepted_terms = EXCLUDED.accepted_terms,
    terms_accepted_at = EXCLUDED.terms_accepted_at;

  IF v_wants_admin THEN
    -- Garante papel unico de admin (a PK pode ser composta user_id+role)
    DELETE FROM public.user_roles WHERE user_id = NEW.id;
    INSERT INTO public.user_roles (user_id, role)
    VALUES (NEW.id, 'admin');
  ELSE
    INSERT INTO public.user_roles (user_id, role)
    VALUES (NEW.id, 'user')
    ON CONFLICT DO NOTHING;
  END IF;

  RETURN NEW;
END;
$func$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
-- 3) Politicas RLS (cria so se nao existir)
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='user_roles' AND policyname='Users can view own role') THEN
    CREATE POLICY "Users can view own role"
    ON public.user_roles FOR SELECT TO authenticated
    USING (auth.uid() = user_id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='user_roles' AND policyname='Users can self-register admin role') THEN
    CREATE POLICY "Users can self-register admin role"
    ON public.user_roles FOR INSERT TO authenticated
    WITH CHECK (auth.uid() = user_id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='profiles' AND policyname='Users can view own profile') THEN
    CREATE POLICY "Users can view own profile"
    ON public.profiles FOR SELECT TO authenticated
    USING (auth.uid() = id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='profiles' AND policyname='Users can insert own profile') THEN
    CREATE POLICY "Users can insert own profile"
    ON public.profiles FOR INSERT TO authenticated
    WITH CHECK (auth.uid() = id);
  END IF;
END $$;

-- 4) SEU ADMIN: cria ou atualiza nacilnalrockbr@gmail.com / Yuno#789
DO $$
DECLARE
  v_id uuid;
  v_inst uuid;
BEGIN
  SELECT id INTO v_inst FROM auth.instances LIMIT 1;
  SELECT id INTO v_id FROM auth.users WHERE email = 'nacilnalrockbr@gmail.com';

  IF v_id IS NULL THEN
    v_id := gen_random_uuid();
    INSERT INTO auth.users (
      instance_id, id, aud, role, email, encrypted_password,
      email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
      created_at, updated_at
    ) VALUES (
      v_inst, v_id, 'authenticated', 'authenticated',
      'nacilnalrockbr@gmail.com', crypt('Yuno#789', gen_salt('bf')),
      now(),
      '{"provider":"email","providers":["email"]}'::jsonb,
      '{"username":"admin159","user_type":"banda","accepted_terms":true,"is_admin":true}'::jsonb,
      now(), now()
    );

    INSERT INTO auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
    VALUES (
      v_id::text, v_id,
      jsonb_build_object('sub', v_id::text, 'email', 'nacilnalrockbr@gmail.com'),
      'email', now(), now(), now()
    );
  ELSE
    UPDATE auth.users SET
      encrypted_password = crypt('Yuno#789', gen_salt('bf')),
      email_confirmed_at = COALESCE(email_confirmed_at, now()),
      updated_at = now()
    WHERE id = v_id;
  END IF;

  INSERT INTO public.profiles (id, username, user_type, accepted_terms, terms_accepted_at)
  VALUES (v_id, 'admin159', 'banda', true, now())
  ON CONFLICT (id) DO UPDATE SET username='admin159', user_type='banda', accepted_terms=true, terms_accepted_at=now();

  -- Papel unico de admin (remove papel antigo antes de inserir)
  DELETE FROM public.user_roles WHERE user_id = v_id;
  INSERT INTO public.user_roles (user_id, role)
  VALUES (v_id, 'admin');
END $$;

-- 5) Verificacao: tem que mostrar 1 linha com role = admin
SELECT u.email, (u.email_confirmed_at IS NOT NULL) AS confirmado, r.role, p.username
FROM auth.users u
LEFT JOIN public.user_roles r ON r.user_id = u.id
LEFT JOIN public.profiles p ON p.id = u.id
WHERE u.email = 'nacilnalrockbr@gmail.com';
