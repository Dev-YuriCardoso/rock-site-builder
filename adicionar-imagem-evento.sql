-- ============================================================
-- ADICIONAR COLUNA DE IMAGEM NA TABELA DE EVENTOS
-- Permite upload de foto no evento em vez de imagem gerada por IA
-- ============================================================

ALTER TABLE public.events ADD COLUMN IF NOT EXISTS image_url text DEFAULT '';

-- Verificar se a coluna foi adicionada
SELECT column_name, data_type 
FROM information_schema.columns 
WHERE table_name = 'events' 
ORDER BY ordinal_position;