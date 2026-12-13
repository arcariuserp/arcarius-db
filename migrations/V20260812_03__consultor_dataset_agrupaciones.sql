-- Agrega agrupaciones y funciones de agregacion al explorador de datasets.
-- La API envia metadatos estructurados; nunca se recibe SQL libre.

alter table rpt_dataset_campo
    add column if not exists agrupable boolean not null default true,
    add column if not exists agregable boolean not null default true,
    add column if not exists agregaciones jsonb not null default '["count"]'::jsonb;

update rpt_dataset_campo
set agregaciones = case
    when tipo_dato in ('number', 'currency') then '["sum", "avg", "count", "max", "min"]'::jsonb
    when tipo_dato = 'date' then '["count", "max", "min"]'::jsonb
    else '["count"]'::jsonb
end;

do $$
begin
    if not exists (
        select 1
        from pg_constraint
        where conname = 'ck_rpt_dataset_campo_agregaciones_json'
          and conrelid = 'rpt_dataset_campo'::regclass
    ) then
        alter table rpt_dataset_campo
            add constraint ck_rpt_dataset_campo_agregaciones_json
            check (jsonb_typeof(agregaciones) = 'array');
    end if;
end;
$$;

create or replace function json_rpt_dataset_detalle(_id_rh_empleado bigint, _id_rpt_dataset bigint)
returns json
language sql
stable
as $$
    select coalesce(
        (
            select json_build_object(
                'id', dataset.id,
                'descripcion', dataset.descripcion,
                'observaciones', dataset.observaciones,
                'campos', coalesce((
                    select json_agg(row_to_json(campos))
                    from (
                        select campo.campo, campo.descripcion, campo.tipo_dato,
                            campo.visible, campo.filtrable, campo.multiple,
                            campo.opciones, campo.agrupable, campo.agregable,
                            campo.agregaciones
                        from rpt_dataset_campo campo
                        where campo.id_rpt_dataset = dataset.id
                        order by campo.orden, campo.descripcion
                    ) campos
                ), '[]'::json)
            )
            from rpt_dataset dataset
            inner join rpt_dataset_empleado permiso
                on permiso.id_rpt_dataset = dataset.id
            where dataset.id = _id_rpt_dataset
              and dataset.activo
              and permiso.id_rh_empleado = _id_rh_empleado
        ),
        '{}'::json
    );
$$;

create function json_rpt_dataset_ejecutar(
    _id_rh_empleado bigint,
    _id_rpt_dataset bigint,
    _filtros jsonb,
    _columnas jsonb,
    _limite integer,
    _desplazamiento integer,
    _agrupaciones jsonb,
    _agregaciones jsonb
)
returns json
language plpgsql
stable
as $$
declare
    _vista regclass;
    _campos text;
    _where text := '';
    _filtro record;
    _datos jsonb := '[]'::jsonb;
    _total bigint := 0;
    _columnas_respuesta jsonb := '[]'::jsonb;
    _campos_agrupacion text;
    _columnas_agrupacion jsonb := '[]'::jsonb;
    _campos_agregacion text;
    _columnas_agregacion jsonb := '[]'::jsonb;
    _group_by text := '';
    _order_by text := '';
    _resumen boolean := jsonb_array_length(coalesce(_agrupaciones, '[]'::jsonb)) > 0
        or jsonb_array_length(coalesce(_agregaciones, '[]'::jsonb)) > 0;
begin
    select relacion.oid::regclass
    into _vista
    from rpt_dataset dataset
    inner join rpt_dataset_empleado permiso
        on permiso.id_rpt_dataset = dataset.id
    inner join pg_class relacion
        on relacion.oid = to_regclass(dataset.vista)
    inner join pg_namespace namespace
        on namespace.oid = relacion.relnamespace
    where dataset.id = _id_rpt_dataset
      and dataset.activo
      and permiso.id_rh_empleado = _id_rh_empleado
      and namespace.nspname = 'tablero'
      and relacion.relname ~ '^vw_ds_[a-z0-9_]+$'
      and relacion.relkind in ('v', 'm');

    if _vista is null then
        raise exception 'Dataset no disponible o vista no autorizada';
    end if;

    for _filtro in
        select campo.campo
        from rpt_dataset_campo campo
        where campo.id_rpt_dataset = _id_rpt_dataset
          and campo.filtrable
          and _filtros ? campo.campo
          and jsonb_array_length(coalesce(_filtros -> campo.campo, '[]'::jsonb)) > 0
    loop
        _where := _where || case when _where = '' then ' where ' else ' and ' end
            || format('%I::text = any (select jsonb_array_elements_text($1 -> %L))', _filtro.campo, _filtro.campo);
    end loop;

    if _resumen then
        with solicitadas as (
            select valor.campo, min(valor.posicion) as posicion
            from jsonb_array_elements_text(coalesce(_agrupaciones, '[]'::jsonb))
                with ordinality valor(campo, posicion)
            group by valor.campo
        )
        select string_agg(format('%I', campo.campo), ', ' order by solicitadas.posicion),
            coalesce(jsonb_agg(jsonb_build_object(
                'name', campo.descripcion,
                'prop', campo.campo,
                'type', case when campo.tipo_dato in ('number', 'currency') then 'number' else 'string' end
            ) order by solicitadas.posicion), '[]'::jsonb)
        into _campos_agrupacion, _columnas_agrupacion
        from solicitadas
        inner join rpt_dataset_campo campo
            on campo.id_rpt_dataset = _id_rpt_dataset
           and campo.campo = solicitadas.campo
           and campo.agrupable;

        with solicitadas as (
            select elemento.valor ->> 'campo' as campo,
                lower(elemento.valor ->> 'funcion') as funcion,
                min(elemento.posicion) as posicion
            from jsonb_array_elements(coalesce(_agregaciones, '[]'::jsonb))
                with ordinality elemento(valor, posicion)
            group by elemento.valor ->> 'campo', lower(elemento.valor ->> 'funcion')
        ), validas as (
            select campo.campo, campo.descripcion, campo.tipo_dato,
                solicitadas.funcion, solicitadas.posicion,
                '__ds_a_' || solicitadas.posicion || '_' || substr(md5(campo.campo), 1, 8) as alias
            from solicitadas
            inner join rpt_dataset_campo campo
                on campo.id_rpt_dataset = _id_rpt_dataset
               and campo.campo = solicitadas.campo
               and campo.agregable
               and campo.agregaciones ? solicitadas.funcion
            where solicitadas.funcion in ('sum', 'avg', 'count', 'max', 'min')
              and (
                  solicitadas.funcion = 'count'
                  or solicitadas.funcion in ('max', 'min')
                  or campo.tipo_dato in ('number', 'currency')
              )
        )
        select string_agg(
                format('%s(%I) as %I', upper(validas.funcion), validas.campo, validas.alias),
                ', ' order by validas.posicion
            ),
            coalesce(jsonb_agg(jsonb_build_object(
                'name', upper(validas.funcion) || ' ' || validas.descripcion,
                'prop', validas.alias,
                'type', case
                    when validas.funcion in ('count', 'sum', 'avg')
                        or validas.tipo_dato in ('number', 'currency') then 'number'
                    else 'string'
                end
            ) order by validas.posicion), '[]'::jsonb)
        into _campos_agregacion, _columnas_agregacion
        from validas;

        _campos := concat_ws(', ', nullif(_campos_agrupacion, ''), nullif(_campos_agregacion, ''));
        _columnas_respuesta := _columnas_agrupacion || _columnas_agregacion;

        if coalesce(_campos, '') = '' then
            raise exception 'No hay agrupaciones o agregaciones permitidas para el dataset';
        end if;

        if coalesce(_campos_agrupacion, '') <> '' then
            _group_by := ' group by ' || _campos_agrupacion;
            _order_by := ' order by ' || _campos_agrupacion;
            execute format(
                'select count(*) from (select 1 from %s%s%s) grupos',
                _vista, _where, _group_by
            ) using _filtros into _total;
        else
            _total := 1;
        end if;

        execute format(
            'select coalesce(jsonb_agg(to_jsonb(datos)), ''[]''::jsonb) '
            || 'from (select %s from %s%s%s%s limit $2 offset $3) datos',
            _campos, _vista, _where, _group_by, _order_by
        ) using _filtros, least(greatest(_limite, 1), 500), greatest(_desplazamiento, 0)
            into _datos;
    else
        select string_agg(format('%I', campo.campo), ', ' order by campo.orden, campo.descripcion),
            coalesce(jsonb_agg(jsonb_build_object(
                'name', campo.descripcion,
                'prop', campo.campo,
                'type', case when campo.tipo_dato in ('number', 'currency') then 'number' else 'string' end
            ) order by campo.orden, campo.descripcion), '[]'::jsonb)
        into _campos, _columnas_respuesta
        from rpt_dataset_campo campo
        where campo.id_rpt_dataset = _id_rpt_dataset
          and campo.visible
          and (
              jsonb_array_length(coalesce(_columnas, '[]'::jsonb)) = 0
              or campo.campo in (select jsonb_array_elements_text(_columnas))
          );

        if _campos is null then
            raise exception 'No hay columnas permitidas para el dataset';
        end if;

        execute format('select count(*) from %s%s', _vista, _where)
            using _filtros into _total;

        execute format(
            'select coalesce(jsonb_agg(to_jsonb(datos)), ''[]''::jsonb) '
            || 'from (select %s from %s%s limit $2 offset $3) datos',
            _campos, _vista, _where
        ) using _filtros, least(greatest(_limite, 1), 500), greatest(_desplazamiento, 0)
            into _datos;
    end if;

    return json_build_object(
        'columnas', _columnas_respuesta,
        'datos', _datos,
        'total', _total,
        'limite', least(greatest(_limite, 1), 500),
        'desplazamiento', greatest(_desplazamiento, 0),
        'modo', case when _resumen then 'resumen' else 'detalle' end
    );
end;
$$;

comment on column rpt_dataset_campo.agrupable is
    'Permite utilizar el campo dentro de GROUP BY en el explorador.';
comment on column rpt_dataset_campo.agregable is
    'Permite aplicar funciones de agregacion autorizadas al campo.';
comment on column rpt_dataset_campo.agregaciones is
    'Lista JSON de funciones permitidas: sum, avg, count, max y min.';
