-- PostgreSQL 13+. Apply to the same database used by CtrAyuda.
-- Publication rule confirmed: classifications 7..43, without status filtering.
-- No source HTML, incident status, publication rules or existing API contracts change.
begin;

do $$
begin
    if current_setting('server_encoding') <> 'UTF8' then
        raise exception 'La busqueda de ayuda requiere una base de datos UTF8';
    end if;
    if to_regprocedure('ayuda.listado(bigint)') is null
        or to_regclass('public.crm_incidencia') is null
        or to_regclass('public.crm_incidencia_clasifica') is null then
        raise exception 'Faltan las dependencias del portal de ayuda';
    end if;
end;
$$;

-- Controlled rich-text HTML, not an HTML sanitizer. Never render this output as trusted HTML.
-- Decode entities AFTER removing markup, so encoded examples remain text.
create or replace function ayuda.html_a_texto(_html text) returns text
language plpgsql immutable parallel safe security invoker
as $$
declare
    _texto text := coalesce(_html, '');
    _salida text := '';
    _token text[];
    _entidad text;
    _codigo integer;
    _entidades constant jsonb := '{
        "nbsp":32,"amp":38,"lt":60,"gt":62,"quot":34,"apos":39,
        "aacute":225,"eacute":233,"iacute":237,"oacute":243,"uacute":250,
        "Aacute":193,"Eacute":201,"Iacute":205,"Oacute":211,"Uacute":218,
        "ntilde":241,"Ntilde":209,"uuml":252,"Uuml":220,
        "agrave":224,"egrave":232,"igrave":236,"ograve":242,"ugrave":249,
        "Agrave":192,"Egrave":200,"Igrave":204,"Ograve":210,"Ugrave":217,
        "auml":228,"euml":235,"iuml":239,"ouml":246,
        "Auml":196,"Euml":203,"Iuml":207,"Ouml":214,
        "acirc":226,"ecirc":234,"icirc":238,"ocirc":244,"ucirc":251,
        "Acirc":194,"Ecirc":202,"Icirc":206,"Ocirc":212,"Ucirc":219,
        "ccedil":231,"Ccedil":199,"szlig":223,"iquest":191,"iexcl":161,
        "copy":169,"reg":174,"trade":8482,"euro":8364,"pound":163,"cent":162,
        "ndash":8211,"mdash":8212,"hellip":8230,"bull":8226,"middot":183,
        "laquo":171,"raquo":187,"lsquo":8216,"rsquo":8217,"ldquo":8220,"rdquo":8221,
        "ordf":170,"ordm":186,"deg":176,"times":215,"divide":247,
        "ensp":32,"emsp":32,"thinsp":32,"zwnj":32,"zwj":32,"shy":32
    }'::jsonb;
begin
    _texto := regexp_replace(_texto, '<!--.*?(-->|$)', ' ', 'gs');
    _texto := regexp_replace(_texto,
        '<(script|style|noscript|iframe|object)\y[^>]*?>.*?(</\1\s*>|$)', ' ', 'gis');
    -- Block elements preserve word boundaries; inline formatting does not split words.
    _texto := regexp_replace(_texto,
        '</?(address|article|aside|blockquote|br|div|dl|dt|dd|fieldset|figcaption|figure|footer|form|h[1-6]|header|hr|li|main|nav|ol|p|pre|section|table|tbody|td|th|thead|tr|ul)\y',
        E' \\&', 'gi');
    -- Quoted attribute values may contain ">"; embedded images/URLs never enter the index.
    _texto := regexp_replace(_texto, $tag$<(?:"[^"]*"|'[^']*'|[^'">])*>$tag$, '', 'g');

    -- Reconstruct once: &amp;lt; remains &lt;, even if &lt; also appears elsewhere.
    for _token in
        select token from regexp_matches(_texto,
            '&(#(?:[0-9]{1,7}|[xX][0-9a-fA-F]{1,6})|[A-Za-z][A-Za-z0-9]+);|([^&]+)|(&)', 'g') as token
    loop
        _entidad := _token[1];
        if _entidad is null then
            _salida := _salida || coalesce(_token[2], _token[3], '');
            continue;
        end if;
        _codigo := null;
        if _entidad ~ '^#[0-9]+$' then
            _codigo := substring(_entidad from 2)::integer;
        elsif _entidad ~ '^#[xX]' then
            _codigo := ('x' || lpad(substring(_entidad from 3), 8, '0'))::bit(32)::integer;
        elsif _entidades ? _entidad then
            _codigo := (_entidades ->> _entidad)::integer;
        end if;
        if _codigo between 1 and 1114111 and _codigo not between 55296 and 57343 then
            _salida := _salida || chr(_codigo);
        elsif _codigo is not null then
            _salida := _salida || ' ';
        else
            _salida := _salida || '&' || _entidad || ';';
        end if;
    end loop;

    return btrim(regexp_replace(replace(_salida, chr(160), ' '), '[[:space:]]+', ' ', 'g'));
end;
$$;

create or replace function ayuda.documento_vector(_titulo text, _problema text, _contenido text)
returns tsvector
language sql immutable parallel safe security invoker
as $$
    select
        setweight(to_tsvector('pg_catalog.spanish'::regconfig, ayuda.html_a_texto(_titulo)), 'A')
        || setweight(to_tsvector('pg_catalog.spanish'::regconfig, ayuda.html_a_texto(_problema)), 'B')
        || setweight(to_tsvector('pg_catalog.spanish'::regconfig, ayuda.html_a_texto(_contenido)), 'C');
$$;

-- Same join/predicate as ayuda.listado for the modules published in the portal.
-- SECURITY INVOKER also preserves any RLS policy of the connected database role.
create or replace function ayuda.documentos_publicos()
returns table(id bigint, descripcion varchar, problema text, solucion text, id_modulo bigint, modulo varchar)
language sql stable security invoker
as $$
    select i.id, i.descripcion, i.problema, i.solucion, c.id, c.descripcion
    from public.crm_incidencia i
    inner join public.crm_incidencia_clasifica c on c.id = i.id_crm_incidencia_clasifica
    where i.id_crm_incidencia_clasifica between 7 and 43;
$$;

-- Expression index: no duplicated table, backfill job, trigger, or stale visibility cache.
-- Rebuild this index if html_a_texto/documento_vector or the spanish dictionary changes.
create index if not exists ix_crm_incidencia_ayuda_fts
    on public.crm_incidencia using gin (ayuda.documento_vector(descripcion, problema, solucion))
    where id_crm_incidencia_clasifica between 7 and 43;

-- ts_headline is NOT an HTML sanitizer. Return segments for escaped Angular interpolation.
create or replace function ayuda.fragmento_busqueda(_texto text, _consulta tsquery)
returns jsonb
language plpgsql stable security invoker
as $$
declare
    _inicio constant text := 'arcariusinicioresaltado';
    _fin constant text := 'arcariusfinresaltado';
    _fragmento text;
begin
    _fragmento := ts_headline('pg_catalog.spanish'::regconfig,
        replace(replace(coalesce(_texto, ''), _inicio, ''), _fin, ''), _consulta,
        'StartSel=arcariusinicioresaltado, StopSel=arcariusfinresaltado, '
        || 'MaxFragments=2, MaxWords=35, MinWords=12, ShortWord=2, FragmentDelimiter= ... ');
    return (
        select coalesce(jsonb_agg(
            jsonb_build_object('texto', parte, 'destacado', posicion % 2 = 0)
            order by posicion), '[]'::jsonb)
        from unnest(string_to_array(replace(_fragmento, _fin, _inicio), _inicio))
            with ordinality as partes(parte, posicion)
        where parte <> ''
    );
end;
$$;

-- Stable engine-neutral response: the API/UI depend on this contract, not on tsvector/tsquery.
create or replace function ayuda.buscar_documentacion(
    _consulta text, _modulo bigint default null, _pagina integer default 0, _tamano integer default 10
) returns jsonb
language plpgsql stable security invoker
as $$
declare
    _terminos tsquery;
    _respuesta jsonb;
begin
    _consulta := btrim(_consulta);
    if _consulta is null or length(_consulta) not between 2 and 200
        or _pagina is null or _pagina not between 0 and 1000
        or _tamano is null or _tamano not between 1 and 20
        or (_modulo is not null and _modulo not between 7 and 43) then
        raise exception 'Parametros de busqueda no validos' using errcode = '22023';
    end if;

    _terminos := websearch_to_tsquery('pg_catalog.spanish'::regconfig, _consulta);
    _respuesta := jsonb_build_object('consulta', _consulta, 'pagina', _pagina,
        'tamanoPagina', _tamano, 'total', 0, 'resultados', '[]'::jsonb);
    -- Stopwords and negative-only queries must not enumerate the whole documentation.
    if numnode(_terminos) = 0 or querytree(_terminos) in ('', 'T') then
        return _respuesta;
    end if;

    with coincidencias as materialized (
        -- Keep base64/HTML out of the materialized candidate set.
        select d.id, d.descripcion,
            ts_rank_cd('{0.05,0.15,0.6,1.0}'::real[],
                ayuda.documento_vector(d.descripcion, d.problema, d.solucion), _terminos, 32) as relevancia
        from ayuda.documentos_publicos() d
        where (_modulo is null or d.id_modulo = _modulo)
            and ayuda.documento_vector(d.descripcion, d.problema, d.solucion) @@ _terminos
    ), pagina as (
        select * from coincidencias
        order by relevancia desc, descripcion, id
        limit _tamano offset (_pagina * _tamano)
    )
    select _respuesta || jsonb_build_object(
        'total', (select count(*) from coincidencias),
        'resultados', coalesce((
            select jsonb_agg(jsonb_build_object(
                'id', p.id, 'idModulo', d.id_modulo, 'modulo', d.modulo,
                'titulo', ayuda.html_a_texto(p.descripcion), 'relevancia', p.relevancia,
                'fragmento', ayuda.fragmento_busqueda(
                    concat_ws(' ', ayuda.html_a_texto(d.problema), ayuda.html_a_texto(d.solucion)), _terminos)
            ) order by p.relevancia desc, p.descripcion, p.id)
            from pagina p
            inner join ayuda.documentos_publicos() d on d.id = p.id
        ), '[]'::jsonb)
    ) into _respuesta;
    return _respuesta;
end;
$$;

comment on function ayuda.documentos_publicos() is
    'Documentacion publica: mismas clasificaciones 7..43 del portal, sin filtros de estatus. SECURITY INVOKER.';
comment on function ayuda.buscar_documentacion(text, bigint, integer, integer) is
    'Busqueda FTS spanish. Pesos titulo A, problema B, solucion C. Fragmentos estructurados, nunca HTML confiable.';

commit;
