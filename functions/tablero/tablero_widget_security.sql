-- Arcarius SI Tablero - Seguridad y eliminacion para tableros dinamicos
-- Ejecutar despues de crear las tablas de widgets/tableros.

create schema if not exists tablero;

create unique index if not exists uq_rpt_tablero_empleado_tablero_empleado
    on rpt_tablero_empleado(id_rpt_tablero, id_rh_empleado);

create or replace function tablero.dashboard_viewer_catalogo(_id_rh_empleado integer)
returns jsonb
language sql
stable
as $$
    select coalesce(jsonb_agg(to_jsonb(src) order by src.orden, src.descripcion), '[]'::jsonb)
    from (
        select
            t.id,
            t.descripcion as nombre,
            t.descripcion,
            t.observaciones,
            coalesce(t.orden, 0) as orden,
            coalesce(t.activo, true) as activo,
            coalesce(t.widget, true) as widget,
            coalesce(count(tw.id), 0)::integer as widgets,
            '/tablero/si-tablero/' || t.id as ruta
        from rpt_tablero t
        inner join rpt_tablero_empleado te on te.id_rpt_tablero = t.id
        left join rpt_tablero_widget tw on tw.id_rpt_tablero = t.id and coalesce(tw.activo, true) = true
        where te.id_rh_empleado = _id_rh_empleado
          and coalesce(t.activo, true) = true
          and coalesce(t.widget, true) = true
        group by t.id, t.descripcion, t.observaciones, t.orden, t.activo, t.widget
    ) src;
$$;

create or replace function tablero.dashboard_viewer_tableros(
    _id_rh_empleado integer,
    _busqueda text default '',
    _activo boolean default null
)
returns jsonb
language sql
stable
as $$
    select coalesce(jsonb_agg(to_jsonb(src) order by src.orden, src.descripcion), '[]'::jsonb)
    from (
        select
            t.id,
            t.descripcion as nombre,
            t.descripcion,
            t.observaciones,
            coalesce(t.orden, 0) as orden,
            coalesce(t.activo, true) as activo,
            coalesce(t.widget, true) as widget,
            coalesce(count(tw.id), 0)::integer as widgets,
            coalesce((
                select jsonb_agg(to_jsonb(f) order by f.orden, f.id)
                from (
                    select
                        f.id,
                        f.clave,
                        f.descripcion,
                        f.tipo,
                        coalesce(f.orden, 0) as orden,
                        coalesce(f.requerido, false) as requerido,
                        coalesce(f.visible, true) as visible,
                        f.valor_inicial as "valorInicial",
                        coalesce(f.configuracion, '{}'::jsonb) as configuracion,
                        coalesce(f.activo, true) as activo,
                        case
                            when o.tipo_origen = 'sql' then 'query'
                            else o.tipo_origen
                        end as "tipoOrigen",
                        o.endpoint,
                        jsonb_build_object(
                            'consultaOpciones', o.consulta_sql,
                            'campoValor', o.campo_valor,
                            'campoDescripcion', o.campo_descripcion,
                            'cacheSegundos', o.cache_segundos
                        ) || coalesce(o.parametros, '{}'::jsonb) as "parametrosOrigen",
                        o.consulta_sql as "consultaOpciones",
                        coalesce(o.parametros->>'funcionOpciones', o.parametros->>'funcion_opciones') as "funcionOpciones",
                        coalesce(o.parametros->'opcionesJson', o.parametros->'options', o.parametros->'opciones') as "opcionesJson"
                    from rpt_tablero_filtro f
                    left join rpt_tablero_filtro_origen o on o.id_rpt_tablero_filtro = f.id and coalesce(o.activo, true) = true
                    where f.id_rpt_tablero = t.id
                ) f
            ), '[]'::jsonb) as filters
        from rpt_tablero t
        inner join rpt_tablero_empleado te on te.id_rpt_tablero = t.id
        left join rpt_tablero_widget tw on tw.id_rpt_tablero = t.id and coalesce(tw.activo, true) = true
        where te.id_rh_empleado = _id_rh_empleado
          and coalesce(t.widget, true) = true
          and (_activo is null or coalesce(t.activo, true) = _activo)
          and (
              coalesce(_busqueda, '') = ''
              or lower(coalesce(t.descripcion, '') || ' ' || coalesce(t.observaciones, '') || ' ' || t.id::text)
                 like '%' || lower(_busqueda) || '%'
          )
        group by t.id, t.descripcion, t.observaciones, t.orden, t.activo, t.widget
    ) src;
$$;

create or replace function tablero.dashboard_viewer_tablero_compartir(
    _id_rh_empleado integer,
    _id_rpt_tablero bigint,
    _id_rh_empleado_destino bigint
)
returns jsonb
language plpgsql
as $$
declare
    _id_permiso bigint;
begin
    if exists (select 1 from rpt_tablero_empleado where id_rpt_tablero = _id_rpt_tablero)
       and not exists (
        select 1
        from rpt_tablero_empleado
        where id_rpt_tablero = _id_rpt_tablero
          and id_rh_empleado = _id_rh_empleado
    ) then
        raise exception 'El usuario no tiene permiso para compartir este tablero';
    end if;

    insert into rpt_tablero_empleado(id_rpt_tablero, id_rh_empleado)
    values (_id_rpt_tablero, _id_rh_empleado_destino)
    on conflict (id_rpt_tablero, id_rh_empleado) do update
    set id_rh_empleado = excluded.id_rh_empleado
    returning id into _id_permiso;

    return (
        select jsonb_build_object(
            'id', te.id,
            'id_rpt_tablero', te.id_rpt_tablero,
            'id_rh_empleado', te.id_rh_empleado,
            'nombre', trim(coalesce(e.nombre, '') || ' ' || coalesce(e.paterno, '') || ' ' || coalesce(e.materno, ''))
        )
        from rpt_tablero_empleado te
        inner join rh_empleado e on e.id = te.id_rh_empleado
        where te.id = _id_permiso
    );
end;
$$;

create or replace function tablero.dashboard_viewer_tablero_permisos(
    _id_rh_empleado integer,
    _id_rpt_tablero bigint
)
returns jsonb
language sql
stable
as $$
    select coalesce(jsonb_agg(to_jsonb(src) order by src.nombre), '[]'::jsonb)
    from (
        select
            te.id,
            te.id_rpt_tablero,
            te.id_rh_empleado,
            trim(coalesce(e.nombre, '') || ' ' || coalesce(e.paterno, '') || ' ' || coalesce(e.materno, '')) as nombre
        from rpt_tablero_empleado te
        inner join rh_empleado e on e.id = te.id_rh_empleado
        where te.id_rpt_tablero = _id_rpt_tablero
          and exists (
              select 1
              from rpt_tablero_empleado propio
              where propio.id_rpt_tablero = _id_rpt_tablero
                and propio.id_rh_empleado = _id_rh_empleado
          )
    ) src;
$$;

create or replace function tablero.dashboard_viewer_tablero_permiso_eliminar(
    _id_rh_empleado integer,
    _id_rpt_tablero bigint,
    _id_rh_empleado_destino bigint
)
returns jsonb
language plpgsql
as $$
begin
    if not exists (
        select 1
        from rpt_tablero_empleado
        where id_rpt_tablero = _id_rpt_tablero
          and id_rh_empleado = _id_rh_empleado
    ) then
        raise exception 'El usuario no tiene permiso para modificar este tablero';
    end if;

    delete from rpt_tablero_empleado
    where id_rpt_tablero = _id_rpt_tablero
      and id_rh_empleado = _id_rh_empleado_destino;

    return jsonb_build_object('id_rpt_tablero', _id_rpt_tablero, 'id_rh_empleado', _id_rh_empleado_destino);
end;
$$;

create or replace function tablero.dashboard_viewer_tablero_eliminar(
    _id_rh_empleado integer,
    _id_rpt_tablero bigint
)
returns jsonb
language plpgsql
as $$
begin
    if not exists (
        select 1
        from rpt_tablero_empleado
        where id_rpt_tablero = _id_rpt_tablero
          and id_rh_empleado = _id_rh_empleado
    ) then
        raise exception 'El usuario no tiene permiso para eliminar este tablero';
    end if;

    delete from rpt_tablero_empleado where id_rpt_tablero = _id_rpt_tablero;
    delete from rpt_tablero_interaccion where id_rpt_tablero = _id_rpt_tablero;
    delete from rpt_tablero_filtro_origen
    where id_rpt_tablero_filtro in (
        select id from rpt_tablero_filtro where id_rpt_tablero = _id_rpt_tablero
    );
    delete from rpt_tablero_filtro where id_rpt_tablero = _id_rpt_tablero;

    if to_regclass('public.rpt_tablero_widget') is not null then
        execute 'delete from rpt_tablero_widget where id_rpt_tablero = $1' using _id_rpt_tablero;
    end if;

    if to_regclass('public.rpt_tablero_detalle_widget') is not null then
        execute 'delete from rpt_tablero_detalle_widget where id_rpt_tablero_detalle in (select id from rpt_tablero_detalle where id_rpt_tablero = $1)' using _id_rpt_tablero;
    end if;

    delete from rpt_tablero where id = _id_rpt_tablero;
    return jsonb_build_object('id', _id_rpt_tablero, 'eliminado', true);
end;
$$;

create or replace function tablero.widget_editor_eliminar(
    _id_rh_empleado integer,
    _id_rpt_widget bigint
)
returns jsonb
language plpgsql
as $$
begin
    if to_regclass('public.rpt_tablero_widget') is not null then
        execute 'delete from rpt_tablero_widget where id_rpt_widget = $1' using _id_rpt_widget;
    end if;

    if to_regclass('public.rpt_tablero_detalle_widget') is not null then
        execute 'delete from rpt_tablero_detalle_widget where id_rpt_widget = $1' using _id_rpt_widget;
    end if;

    delete from rpt_widget_interaccion
    where id_rpt_widget_version in (select id from rpt_widget_version where id_rpt_widget = _id_rpt_widget);

    delete from rpt_widget_columna
    where id_rpt_widget_version in (select id from rpt_widget_version where id_rpt_widget = _id_rpt_widget);

    delete from rpt_widget_parametro
    where id_rpt_widget_version in (select id from rpt_widget_version where id_rpt_widget = _id_rpt_widget);

    delete from rpt_widget_ejecucion
    where id_rpt_widget_version in (select id from rpt_widget_version where id_rpt_widget = _id_rpt_widget);

    delete from rpt_widget_version where id_rpt_widget = _id_rpt_widget;
    delete from rpt_widget where id = _id_rpt_widget;

    return jsonb_build_object('id', _id_rpt_widget, 'eliminado', true);
end;
$$;
