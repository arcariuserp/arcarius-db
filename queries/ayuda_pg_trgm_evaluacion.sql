-- Optional, read-only evaluation. Not part of the FTS migration.
-- Requires pg_trgm already reviewed/installed in public by a DBA.
-- This script never installs extensions or broadens the search endpoint.
begin;
do $$
begin
    if not exists (
        select 1 from pg_extension e join pg_namespace n on n.oid = e.extnamespace
        where e.extname = 'pg_trgm' and n.nspname = 'public'
    ) then
        raise exception 'Evaluacion opcional: instalar/revisar pg_trgm o adaptar su esquema primero';
    end if;
end;
$$;

select public.similarity('factrura', 'factura') as ejemplo_error,
    public.similarity('compra', 'factura') as ejemplo_no_relacionado;

-- Use title text only, and the exact same visibility boundary as FTS.
explain (analyze, buffers)
select d.id, d.id_modulo, d.modulo, ayuda.html_a_texto(d.descripcion) as titulo,
    public.similarity(lower(ayuda.html_a_texto(d.descripcion)), 'factrura') as similitud
from ayuda.documentos_publicos() d
where lower(ayuda.html_a_texto(d.descripcion)) operator(public.%) 'factrura'
order by similitud desc, d.id
limit 10;

rollback;
