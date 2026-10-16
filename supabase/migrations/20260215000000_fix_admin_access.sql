-- ============================================================
-- FIX ADMIN ACCESS - permite auto-cadastro como admin
-- Data: 2026-02-15
-- Resolve o problema "ovo e galinha" do RLS:
-- antes só admin podia criar admin, então ninguém conseguia
-- ser o primeiro admin pelo site.
-- ============================================================

-- 1. Recria handle_new_user para criar profile + role automaticamente
-- SECURITY DEFINER = roda com permissão total, fura o RLS de propósito
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_username text;
  v_usertype public.user_type;
  v_accepted boolean;
  v_wants_admin boolean;
BEGIN
  v_username := COALESCE(NULLIF(NEW.raw_user_meta_data->>'username', ''), split_part(NEW.email, '@', 1));
  BEGIN
    v_usertype := COALESCE((NEW.raw_user_meta_data->>'user_type')::public.user_type, 'fã'::public.user_type);
  EXCEPTION WHEN OTHERS THEN
    v_usertype := 'fã'::public.user_type;
  END;
  v_accepted := COALESCE((NEW.raw_user_meta_data->>'accepted_terms')::boolean, true);
  v_wants_admin := COALESCE((NEW.raw_user_meta_data->>'is_admin')::boolean, false);

  -- profile (idempotente)
  INSERT INTO public.profiles (id, username, user_type, accepted_terms, terms_accepted_at)
  VALUES (
    NEW.id,
    v_username,
    v_usertype,
    v_accepted,
    CASE WHEN v_accepted THEN now() ELSE NULL END
  )
  ON CONFLICT (id) DO UPDATE SET
    username = EXCLUDED.username,
    accepted_terms = EXCLUDED.accepted_terms,
    terms_accepted_at = EXCLUDED.terms_accepted_at;

  -- OBS: não mexemos em auth.users aqui (evita recursão/erro no signup).
  -- Se o login imediato pedir confirmação de email, desative em:
  -- Supabase Dashboard > Authentication > Providers > Email > "Confirm email" OFF.

  -- role automática: admin se pediu, senão user comum
  -- (DELETE antes para funcionar com PK simples ou composta)
  IF v_wants_admin THEN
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
$$;

-- Garante trigger ligado em auth.users
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 2. Libera auto-cadastro de admin pelo site (é o que você pediu:
-- qualquer cadastro com is_admin=true já nasce admin, sem SQL manual)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'user_roles'
    AND policyname = 'Users can self-register admin role'
  ) THEN
    CREATE POLICY "Users can self-register admin role"
    ON public.user_roles FOR INSERT TO authenticated
    WITH CHECK (auth.uid() = user_id);
  END IF;
END $$;

-- 3. Permite o próprio usuário ler o próprio papel (login verifica isso)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'user_roles'
    AND policyname = 'Users can view own role'
  ) THEN
    CREATE POLICY "Users can view own role"
    ON public.user_roles FOR SELECT TO authenticated
    USING (auth.uid() = user_id);
  END IF;
END $$;
