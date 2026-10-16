-- ============================================================
-- RESTAURACAO COMPLETA DO BANCO - Rock Site Builder
-- Projeto Supabase: iwhkeenpkdgivvikmeth
-- Como usar: cole TUDO no SQL Editor do Supabase e clique em Run.
-- O script e idempotente: pode rodar varias vezes sem duplicar nada.
-- Recria tudo que o site precisa: clientes e bandas (profiles),
-- papéis (user_roles), eventos, produtos, pedidos de pagamento,
-- posts, curtidas, comentarios, seguidores, classificados,
-- conteudos, destaques da home, chat, configuracoes e o admin.
-- Nomes e comentarios em portugues.
-- Login do admin: nacilnalrockbr@gmail.com | Senha: Yuno#789
-- ============================================================

-- 0) Extensoes necessarias
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- 1) Tipos (enums) usados pelo site
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'tipo_usuario') THEN
    CREATE TYPE public.tipo_usuario AS ENUM ('fã', 'banda');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'user_type') THEN
    CREATE TYPE public.user_type AS ENUM ('fã', 'banda');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'papel_app') THEN
    CREATE TYPE public.papel_app AS ENUM ('admin', 'moderator', 'user');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'app_role') THEN
    CREATE TYPE public.app_role AS ENUM ('admin', 'moderator', 'user');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'tipo_conteudo') THEN
    CREATE TYPE public.tipo_conteudo AS ENUM ('spotify_link', 'youtube_link', 'bandcamp_link', 'soundcloud_link');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'content_type') THEN
    CREATE TYPE public.content_type AS ENUM ('spotify_link', 'youtube_link', 'bandcamp_link', 'soundcloud_link');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'status_produto') THEN
    CREATE TYPE public.status_produto AS ENUM ('active', 'sold', 'inactive');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'product_status') THEN
    CREATE TYPE public.product_status AS ENUM ('active', 'sold', 'inactive');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'status_pedido_pagamento') THEN
    CREATE TYPE public.status_pedido_pagamento AS ENUM ('pending', 'approved', 'rejected');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'payment_request_status') THEN
    CREATE TYPE public.payment_request_status AS ENUM ('pending', 'approved', 'rejected');
  END IF;
END $$;

-- Garante valores novos nos enums (se o tipo ja existia antigo)
ALTER TYPE public.content_type ADD VALUE IF NOT EXISTS 'bandcamp_link';
ALTER TYPE public.content_type ADD VALUE IF NOT EXISTS 'soundcloud_link';
ALTER TYPE public.tipo_conteudo ADD VALUE IF NOT EXISTS 'bandcamp_link';
ALTER TYPE public.tipo_conteudo ADD VALUE IF NOT EXISTS 'soundcloud_link';

-- 2) Tabela de clientes e bandas (perfis)
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username text NOT NULL DEFAULT '',
  bio text DEFAULT '',
  avatar_url text DEFAULT '',
  banner_url text DEFAULT '',
  user_type public.user_type NOT NULL DEFAULT 'fã',
  genre text DEFAULT '',
  subgenre text DEFAULT '',
  estado text DEFAULT '',
  pix_link text DEFAULT '',
  pix_qrcode_url text DEFAULT '',
  is_suspended boolean NOT NULL DEFAULT false,
  product_slots integer NOT NULL DEFAULT 0,
  accepted_terms boolean NOT NULL DEFAULT false,
  terms_accepted_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Colunas que podem faltar em bancos antigos
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS username text NOT NULL DEFAULT '';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS bio text DEFAULT '';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS avatar_url text DEFAULT '';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS banner_url text DEFAULT '';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS genre text DEFAULT '';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS subgenre text DEFAULT '';

-- 3) Tabela de papeis (quem e admin / moderador / usuario)
CREATE TABLE IF NOT EXISTS public.user_roles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role public.app_role NOT NULL,
  UNIQUE (user_id, role)
);

-- 4) Eventos das bandas (com foto opcional)
CREATE TABLE IF NOT EXISTS public.events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  artist_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title text NOT NULL,
  date timestamptz NOT NULL,
  location text NOT NULL,
  city text NOT NULL DEFAULT '',
  state text NOT NULL DEFAULT '',
  image_url text,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.events ADD COLUMN IF NOT EXISTS city text NOT NULL DEFAULT '';
ALTER TABLE public.events ADD COLUMN IF NOT EXISTS state text NOT NULL DEFAULT '';
ALTER TABLE public.events ADD COLUMN IF NOT EXISTS image_url text;

-- 5) Produtos a venda (salvos pelos donos)
CREATE TABLE IF NOT EXISTS public.products (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text NOT NULL DEFAULT '',
  price numeric(10,2) NOT NULL CHECK (price >= 0),
  image_url text,
  category text NOT NULL DEFAULT '',
  status public.product_status NOT NULL DEFAULT 'active',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- 6) Pedidos de pagamento (compra de espacos de produto)
CREATE TABLE IF NOT EXISTS public.payment_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  band_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  proof_url text NOT NULL,
  status public.payment_request_status NOT NULL DEFAULT 'pending',
  slots_requested integer NOT NULL DEFAULT 1 CHECK (slots_requested > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  reviewed_at timestamptz,
  reviewed_by uuid REFERENCES public.profiles(id)
);

-- 7) Publicacoes das bandas
CREATE TABLE IF NOT EXISTS public.posts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  artist_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  text text NOT NULL DEFAULT '',
  image_url text,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 8) Curtidas nas publicacoes
CREATE TABLE IF NOT EXISTS public.post_likes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  post_id uuid NOT NULL REFERENCES public.posts(id) ON DELETE CASCADE,
  user_id uuid NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(post_id, user_id)
);

-- 9) Comentarios nas bandas
CREATE TABLE IF NOT EXISTS public.comments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  artist_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  username text NOT NULL,
  text text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 10) Seguidores (fas seguem bandas)
CREATE TABLE IF NOT EXISTS public.follows (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  follower_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  following_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(follower_id, following_id)
);

-- 11) Classificados (anuncios dos usuarios)
CREATE TABLE IF NOT EXISTS public.classifieds (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  category text NOT NULL DEFAULT '',
  estado text NOT NULL DEFAULT '',
  description text NOT NULL DEFAULT '',
  title text NOT NULL DEFAULT '',
  contact text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 12) Conteudos (links spotify / youtube / bandcamp / soundcloud)
CREATE TABLE IF NOT EXISTS public.content (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  artist_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  type public.content_type NOT NULL,
  url text NOT NULL,
  title text NOT NULL,
  is_exclusive boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.content ADD COLUMN IF NOT EXISTS is_exclusive boolean NOT NULL DEFAULT false;

-- 13) Destaques da pagina inicial
CREATE TABLE IF NOT EXISTS public.home_featured (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  band_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  section_name text NOT NULL DEFAULT 'destaque',
  display_order integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 14) Chat de negociacao (salas e mensagens)
CREATE TABLE IF NOT EXISTS public.chat_rooms (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  participant_a uuid NOT NULL,
  participant_b uuid NOT NULL,
  product_id uuid REFERENCES public.products(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(participant_a, participant_b, product_id)
);
CREATE TABLE IF NOT EXISTS public.messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  room_id uuid NOT NULL REFERENCES public.chat_rooms(id) ON DELETE CASCADE,
  sender_id uuid NOT NULL,
  text text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 15) Configuracoes do site (chave / valor)
CREATE TABLE IF NOT EXISTS public.site_settings (
  key text PRIMARY KEY,
  value text NOT NULL DEFAULT '',
  updated_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS estado text DEFAULT '';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS pix_link text DEFAULT '';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS pix_qrcode_url text DEFAULT '';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS is_suspended boolean NOT NULL DEFAULT false;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS product_slots integer NOT NULL DEFAULT 0;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS accepted_terms boolean NOT NULL DEFAULT false;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS terms_accepted_at timestamptz;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS created_at timestamptz NOT NULL DEFAULT now();
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now();
