-- Regression tests after V20261028_01, PostgreSQL 13+, UTF8.
-- Uses only temporary fixtures/read-only production queries; no incident writes.
-- Execute with psql -v ON_ERROR_STOP=1 -f ayuda_busqueda_fts.sql
begin;

do $test$
declare
    _consulta tsquery := websearch_to_tsquery('pg_catalog.spanish', 'factura');
    _titulo real;
    _problema real;
    _contenido real;
    _fragmento jsonb;
begin
    if ayuda.html_a_texto(null) <> ''
        or ayuda.html_a_texto('<p>Una <b>fac</b>tura</p><div>nueva<br>prueba</div>') <> 'Una factura nueva prueba'
        or ayuda.html_a_texto('<p title="a > b">Visible<img src="data:image/png;base64,INVISIBLE" alt="ATRIBUTO"></p>') <> 'Visible'
        or ayuda.html_a_texto('<script>OCULTO</script><style>OCULTO</style><!-- OCULTO --><p>Visible</p>') <> 'Visible'
        or ayuda.html_a_texto('<script>OCULTO') <> ''
        or ayuda.html_a_texto('A&nbsp;B &amp; C &#241; &#xF3; &#0; &#xD800;')
            <> ('A B & C ' || chr(241) || ' ' || chr(243))
        or ayuda.html_a_texto('&amp;lt; &lt; &desconocida;') <> '&lt; < &desconocida;' then
        raise exception 'Fallo HTML/texto: etiquetas, atributos, entidades o limites';
    end if;

    if ayuda.documento_vector(null, null, null) <> ''::tsvector
        or not (ayuda.documento_vector('Facturas', '', '') @@ _consulta)
        or (ayuda.documento_vector('', '<img src="data:image/png;base64,FACTURA">', '') @@ _consulta) then
        raise exception 'Fallo stemming/vector o se indexaron atributos de imagen';
    end if;

    _titulo := ts_rank_cd('{0.05,0.15,0.6,1.0}'::real[], ayuda.documento_vector('factura', '', ''), _consulta, 32);
    _problema := ts_rank_cd('{0.05,0.15,0.6,1.0}'::real[], ayuda.documento_vector('', 'factura', ''), _consulta, 32);
    _contenido := ts_rank_cd('{0.05,0.15,0.6,1.0}'::real[], ayuda.documento_vector('', '', 'factura'), _consulta, 32);
    if not (_titulo > _problema and _problema > _contenido) then
        raise exception 'No se respeta prioridad titulo > problema > solucion';
    end if;

    _fragmento := ayuda.fragmento_busqueda(
        'Una factura de ejemplo. arcariusinicioresaltado texto arcariusfinresaltado', _consulta);
    if jsonb_typeof(_fragmento) <> 'array'
        or not exists (select 1 from jsonb_array_elements(_fragmento) p where (p->>'destacado')::boolean)
        or exists (select 1 from jsonb_array_elements(_fragmento) p
            where jsonb_typeof(p->'texto') <> 'string' or jsonb_typeof(p->'destacado') <> 'boolean') then
        raise exception 'Fragmento no estructurado o no resaltado';
    end if;

    if (ayuda.buscar_documentacion('de la')->>'total')::bigint <> 0
        or (ayuda.buscar_documentacion('-factura')->>'total')::bigint <> 0
        or jsonb_typeof(ayuda.buscar_documentacion('zzpruebainexistente')->'resultados') <> 'array' then
        raise exception 'Fallo consulta vacia, negativa o sin resultados';
    end if;

    begin
        perform ayuda.buscar_documentacion('factura', 1);
        raise exception 'Se acepto una clasificacion no publica';
    exception when invalid_parameter_value then null;
    end;
    begin
        perform ayuda.buscar_documentacion('factura', null, 0, 100);
        raise exception 'Se acepto un tamano de pagina no valido';
    exception when invalid_parameter_value then null;
    end;
    if exists (
        select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
        where n.nspname = 'ayuda' and p.proname in
            ('documentos_publicos', 'buscar_documentacion', 'documento_vector', 'html_a_texto', 'fragmento_busqueda')
            and p.prosecdef
    ) then
        raise exception 'La busqueda no debe eludir permisos/RLS con SECURITY DEFINER';
    end if;
end;
$test$;

-- Live visibility parity: exactly the union of the current portal module listings.
do $test$
begin
    if exists (
        with listados as (
            select registro.id
            from generate_series(7, 43) modulo
            cross join lateral jsonb_to_recordset(coalesce(ayuda.listado(modulo::bigint), '[]'::jsonb))
                as registro(id bigint)
        ), visibles as (select id from ayuda.documentos_publicos())
        select 1 from (
            (select id from listados except select id from visibles)
            union all
            (select id from visibles except select id from listados)
        ) diferencias
    ) then
        raise exception 'La visibilidad difiere de ayuda.listado: revisar antes de desplegar';
    end if;
end;
$test$;

-- Prove expression index maintenance without modifying any real incident or firing its triggers.
create temporary table ayuda_fts_fixture (
    id bigint, descripcion varchar, problema text, solucion text, id_modulo bigint
) on commit drop;
create index on ayuda_fts_fixture using gin (ayuda.documento_vector(descripcion, problema, solucion))
    where id_modulo between 7 and 43;
insert into ayuda_fts_fixture values
    (1, 'factura', '', '', 7), (2, '', 'factura', '', 8),
    (3, '', '', 'factura', 9), (4, 'factura interna', '', '', 1),
    (5, 'contenido anterior', '', '', 10);
update ayuda_fts_fixture set solucion = '<p>facturas</p>' where id = 5;
update ayuda_fts_fixture set id_modulo = 1 where id = 3;
do $test$
begin
    if (select array_agg(id order by id) from ayuda_fts_fixture
        where id_modulo between 7 and 43
            and ayuda.documento_vector(descripcion, problema, solucion)
                @@ websearch_to_tsquery('pg_catalog.spanish', 'factura')) <> array[1,2,5]::bigint[] then
        raise exception 'Fallo actualizacion automatica del indice o retiro de visibilidad';
    end if;
end;
$test$;

-- Inspect the GIN plan. A sequential scan can still be optimal for ~500 rows.
set local enable_seqscan = off;
explain (costs off)
select id from public.crm_incidencia
where id_crm_incidencia_clasifica between 7 and 43
    and ayuda.documento_vector(descripcion, problema, solucion)
        @@ websearch_to_tsquery('pg_catalog.spanish', 'factura');

rollback;
