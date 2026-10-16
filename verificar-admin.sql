-- ============================================================
-- VERIFICAR SE O ADMIN EXISTE NO SEU PROJETO SUPABASE
-- Projeto: iwhkeenpkdgivvikmeth
-- ============================================================

SELECT u.email, u.email_confirmed_at IS NOT NULL AS email_confirmado, r.role, p.username
FROM auth.users u
JOIN public.user_roles r ON r.user_id = u.id
LEFT JOIN public.profiles p ON p.id = u.id
WHERE u.email = 'admin@159';

-- Se não retornar nada, o admin não foi criado neste projeto.
-- Rode o script criar-admin.sql neste mesmo projeto.