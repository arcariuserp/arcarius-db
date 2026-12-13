-- Run only after reverting/disabling the new API search endpoint.
-- Removes only the objects introduced by V20261028_01. Source HTML is untouched.
begin;
drop function if exists ayuda.buscar_documentacion(text, bigint, integer, integer);
drop function if exists ayuda.fragmento_busqueda(text, tsquery);
drop index if exists public.ix_crm_incidencia_ayuda_fts;
drop function if exists ayuda.documentos_publicos();
drop function if exists ayuda.documento_vector(text, text, text);
drop function if exists ayuda.html_a_texto(text);
commit;
