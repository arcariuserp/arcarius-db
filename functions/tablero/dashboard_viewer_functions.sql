-- Funciones: DashboardViewer
-- Schema: tablero
-- Proposito:
--   Contratos PostgreSQL consumidos por CtrDashboardViewer en ArcariusServices10.1.
--
-- Endpoints API relacionados:
--   GET  /api/tablero/DashboardViewer/catalogo
--   GET  /api/tablero/DashboardViewer/tableros
--   POST /api/tablero/DashboardViewer/tableros
--   GET  /api/tablero/DashboardViewer/{id}
--   GET  /api/tablero/DashboardViewer/{id}/filters/{filterId}/options
--   POST /api/tablero/DashboardViewer/{id}/widgets/query
--   POST /api/tablero/DashboardViewer/{id}/widgets/{widgetId}/refresh
--
-- Requisitos de tablas:
--   rpt_tablero
--   rpt_tablero_detalle
--   rpt_tablero_filtro
--   rpt_tablero_detalle_filtro
--   rpt_tablero_filtro_origen
--   rpt_tablero_interaccion
--
-- Nota:
--   Estas funciones no ejecutan SQL recibido desde Angular.
--   Cada widget debe configurar en rpt_tablero_detalle.configuracion la clave:
--     "funcion_datos": "schema.funcion"
--   La funcion de datos del widget debe existir y devolver jsonb con firma:
--     funcion(integer, bigint, bigint, jsonb)
--   Parametros:
--     1. numero_credencial
--     2. id_rpt_tablero
--     3. id_rpt_tablero_detalle
--     4. filtros jsonb permitidos para el widget

create schema if not exists tablero;

create or replace function tablero.dashboard_viewer_funcion_valida(
    p_funcion text
)
returns boolean
language plpgsql
stable
as $$
begin
    return p_funcion is not null
       and p_funcion ~ '^[a-zA-Z_][a-zA-Z0-9_]*[.][a-zA-Z_][a-zA-Z0-9_]*$'
       and lower(split_part(p_funcion, '.', 1)) not in ('pg_catalog', 'information_schema');
end;
$$;

create or replace function tablero.dashboard_viewer_usuario_tiene_acceso(
    p_numero_credencial integer,
    p_id_tablero bigint
)
returns boolean
language plpgsql
stable
as $$
begin
    -- Punto de extension para permisos por usuario.
    -- Sustituir por la relacion real cuando quede documentada.
    return p_numero_credencial is not null and p_id_tablero is not null;
end;
$$;

do $$
begin
    if to_regclass('rpt_tablero_filtro_origen') is not null then
        alter table rpt_tablero_filtro_origen
        add column if not exists campo_valor varchar(80) default 'id',
        add column if not exists campo_etiqueta varchar(80) default 'descripcion';

        update rpt_tablero_filtro_origen
           set campo_valor = coalesce(nullif(campo_valor, ''), 'id'),
               campo_etiqueta = coalesce(nullif(campo_etiqueta, ''), 'descripcion');

        alter table rpt_tablero_filtro_origen
        drop constraint if exists ck_rpt_tablero_filtro_origen_tipo;

        alter table rpt_tablero_filtro_origen
        add constraint ck_rpt_tablero_filtro_origen_tipo check (
            tipo_origen in ('estatico', 'endpoint', 'funcion', 'query')
        );

        alter table rpt_tablero_filtro_origen
        drop constraint if exists ck_rpt_tablero_filtro_origen_contenido;

        alter table rpt_tablero_filtro_origen
        add constraint ck_rpt_tablero_filtro_origen_contenido check (
            tipo_origen <> 'query'
            or coalesce(
                nullif(parametros ->> 'consultaOpciones', ''),
                nullif(parametros ->> 'queryOpciones', ''),
                nullif(parametros ->> 'optionsQuery', '')
            ) is not null
        );
    end if;
end;
$$;

create or replace function tablero.dashboard_viewer_catalogo(
    p_numero_credencial integer
)
returns jsonb
language plpgsql
stable
as $$
declare
    v_tablero record;
    v_widgets integer;
    v_resultado jsonb := '[]'::jsonb;
begin
    if p_numero_credencial is null then
        raise exception 'Usuario no valido para consultar tableros';
    end if;

    for v_tablero in
        select
            t.id,
            t.nombre,
            t.descripcion,
            t.activo
        from rpt_tablero t
        where t.activo
          and coalesce(t.widget, false)
          and tablero.dashboard_viewer_usuario_tiene_acceso(p_numero_credencial, t.id)
        order by t.nombre, t.id
    loop
        v_widgets := 0;

        if to_regclass('rpt_tablero_widget') is not null then
            execute
                'select count(*)::integer from rpt_tablero_widget where id_rpt_tablero = $1 and activo'
            into v_widgets
            using v_tablero.id;
        end if;

        v_resultado := v_resultado || jsonb_build_array(jsonb_build_object(
            'id', v_tablero.id,
            'nombre', v_tablero.nombre,
            'descripcion', v_tablero.descripcion,
            'activo', v_tablero.activo,
            'widget', true,
            'widgets', coalesce(v_widgets, 0),
            'ruta', '/tablero/si-tablero/' || v_tablero.id::text
        ));
    end loop;

    return v_resultado;
end;
$$;

create or replace function tablero.dashboard_viewer_tableros(
    p_numero_credencial integer,
    p_busqueda text default '',
    p_activo boolean default null
)
returns jsonb
language plpgsql
stable
as $$
begin
    if p_numero_credencial is null then
        raise exception 'Usuario no valido para consultar tableros';
    end if;

    return coalesce((
        select jsonb_agg(
            jsonb_build_object(
                'id', t.id,
                'nombre', t.descripcion,
                'descripcion', t.descripcion,
                'observaciones', t.observaciones,
                'orden', t.orden,
                'activo', t.activo,
                'widget', coalesce(t.widget, false),
                'widgets', coalesce((
                    select count(*)::integer
                    from rpt_tablero_widget tw
                    where tw.id_rpt_tablero = t.id
                      and tw.activo
                ), 0),
                'filters', coalesce((
                    select jsonb_agg(
                        jsonb_build_object(
                            'id', f.id,
                            'clave', f.clave,
                            'descripcion', f.descripcion,
                            'tipo', f.tipo,
                            'orden', f.orden,
                            'requerido', f.requerido,
                            'visible', f.visible,
                            'valorInicial', f.valor_inicial,
                            'configuracion', coalesce(f.configuracion, '{}'::jsonb),
                            'activo', f.activo,
                            'tipoOrigen', fo.tipo_origen,
                            'endpoint', fo.endpoint,
                            'campoValor', coalesce(fo.campo_valor, 'id'),
                            'campoEtiqueta', coalesce(fo.campo_etiqueta, 'descripcion'),
                            'parametrosOrigen', coalesce(fo.parametros, '{}'::jsonb),
                            'consultaOpciones', coalesce(
                                fo.parametros ->> 'consultaOpciones',
                                fo.parametros ->> 'queryOpciones',
                                fo.parametros ->> 'optionsQuery',
                                ''
                            ),
                            'funcionOpciones', coalesce(
                                fo.parametros ->> 'funcion_opciones',
                                fo.parametros ->> 'optionsFunction',
                                ''
                            ),
                            'opcionesJson', coalesce(
                                fo.parametros -> 'options',
                                fo.parametros -> 'opciones',
                                '[]'::jsonb
                            )
                        )
                        order by f.orden, f.id
                    )
                    from rpt_tablero_filtro f
                    left join rpt_tablero_filtro_origen fo
                      on fo.id_rpt_tablero_filtro = f.id
                     and fo.activo
                    where f.id_rpt_tablero = t.id
                      and f.activo
                ), '[]'::jsonb),
                'ruta', '/tablero/si-tablero/' || t.id::text
            )
            order by t.orden, t.descripcion, t.id
        )
        from rpt_tablero t
        where (p_activo is null or t.activo = p_activo)
          and coalesce(t.widget, false)
          and (
              coalesce(p_busqueda, '') = ''
              or t.descripcion ilike '%' || p_busqueda || '%'
              or t.observaciones ilike '%' || p_busqueda || '%'
              or t.id::text = p_busqueda
          )
          and tablero.dashboard_viewer_usuario_tiene_acceso(p_numero_credencial, t.id)
    ), '[]'::jsonb);
end;
$$;

create or replace function tablero.dashboard_viewer_tablero_guardar(
    p_numero_credencial integer,
    p_id_tablero bigint,
    p_descripcion text,
    p_observaciones text default '',
    p_orden integer default 0,
    p_activo boolean default true,
    p_filtros jsonb default '[]'::jsonb
)
returns jsonb
language plpgsql
volatile
as $$
declare
    v_id_tablero bigint;
    v_filtro jsonb;
    v_id_filtro bigint;
    v_clave text;
    v_tipo text;
    v_tipo_origen text;
    v_endpoint text;
    v_parametros_origen jsonb;
begin
    if p_numero_credencial is null then
        raise exception 'Usuario no valido para guardar tableros';
    end if;

    if coalesce(trim(p_descripcion), '') = '' then
        raise exception 'La descripcion del tablero es requerida';
    end if;

    if coalesce(p_id_tablero, -1) > 0 then
        if not tablero.dashboard_viewer_usuario_tiene_acceso(p_numero_credencial, p_id_tablero) then
            raise exception 'El usuario no tiene acceso al tablero %', p_id_tablero;
        end if;

        update rpt_tablero
           set descripcion = trim(p_descripcion),
               observaciones = coalesce(p_observaciones, ''),
               orden = coalesce(p_orden, 0),
               activo = coalesce(p_activo, true)
         where id = p_id_tablero
           and coalesce(widget, false)
         returning id
          into v_id_tablero;

        if v_id_tablero is null then
            raise exception 'Tablero % inexistente', p_id_tablero;
        end if;
    else
        insert into rpt_tablero (
            descripcion,
            observaciones,
            orden,
            activo
        ) values (
            trim(p_descripcion),
            coalesce(p_observaciones, ''),
            coalesce(p_orden, 0),
            coalesce(p_activo, true)
        )
        returning id
        into v_id_tablero;
    end if;

    delete from rpt_tablero_filtro_origen
    where id_rpt_tablero_filtro in (
        select id
        from rpt_tablero_filtro
        where id_rpt_tablero = v_id_tablero
    );

    delete from rpt_tablero_filtro
    where id_rpt_tablero = v_id_tablero;

    for v_filtro in
        select value
        from jsonb_array_elements(coalesce(p_filtros, '[]'::jsonb)) value
    loop
        v_clave := btrim(coalesce(
            nullif(v_filtro ->> 'clave', ''),
            nullif(v_filtro ->> 'id', '')
        ));
        v_tipo := lower(btrim(coalesce(
            nullif(v_filtro ->> 'tipo', ''),
            nullif(v_filtro ->> 'type', ''),
            'text'
        )));

        if v_clave is null or v_clave = '' then
            raise exception 'La clave del filtro es requerida';
        end if;

        if v_tipo not in ('date', 'date-range', 'year', 'month', 'select', 'multi-select', 'number', 'text', 'boolean') then
            raise exception 'Tipo de filtro % no soportado', v_tipo;
        end if;

        insert into rpt_tablero_filtro (
            id_rpt_tablero,
            clave,
            descripcion,
            tipo,
            orden,
            requerido,
            visible,
            valor_inicial,
            configuracion,
            activo
        ) values (
            v_id_tablero,
            v_clave,
            coalesce(nullif(btrim(v_filtro ->> 'descripcion'), ''), v_clave),
            v_tipo,
            coalesce(nullif(v_filtro ->> 'orden', '')::integer, 0),
            coalesce(nullif(v_filtro ->> 'requerido', '')::boolean, false),
            coalesce(nullif(v_filtro ->> 'visible', '')::boolean, true),
            case when v_filtro ? 'valorInicial' then v_filtro -> 'valorInicial' else null end,
            coalesce(v_filtro -> 'configuracion', '{}'::jsonb),
            coalesce(nullif(v_filtro ->> 'activo', '')::boolean, true)
        )
        returning id
        into v_id_filtro;

        v_tipo_origen := lower(btrim(coalesce(
            nullif(v_filtro ->> 'tipoOrigen', ''),
            nullif(v_filtro ->> 'sourceType', '')
        )));
        v_endpoint := nullif(btrim(coalesce(v_filtro ->> 'endpoint', '')), '');
        v_parametros_origen := coalesce(v_filtro -> 'parametrosOrigen', '{}'::jsonb);

        if v_tipo_origen = 'estatico' then
            v_parametros_origen := v_parametros_origen || jsonb_build_object(
                'options',
                coalesce(
                    v_filtro -> 'opcionesJson',
                    v_filtro -> 'options',
                    v_parametros_origen -> 'options',
                    v_parametros_origen -> 'opciones',
                    '[]'::jsonb
                )
            );
        elsif v_tipo_origen = 'query' then
            v_parametros_origen := v_parametros_origen || jsonb_build_object(
                'consultaOpciones',
                coalesce(
                    nullif(v_filtro ->> 'consultaOpciones', ''),
                    nullif(v_filtro ->> 'queryOpciones', ''),
                    nullif(v_parametros_origen ->> 'consultaOpciones', ''),
                    nullif(v_parametros_origen ->> 'queryOpciones', ''),
                    ''
                )
            );
        elsif v_tipo_origen = 'funcion' then
            v_parametros_origen := v_parametros_origen || jsonb_build_object(
                'funcion_opciones',
                coalesce(
                    nullif(v_filtro ->> 'funcionOpciones', ''),
                    nullif(v_filtro ->> 'optionsFunction', ''),
                    nullif(v_parametros_origen ->> 'funcion_opciones', ''),
                    nullif(v_parametros_origen ->> 'optionsFunction', ''),
                    ''
                )
            );
        end if;

        if v_tipo_origen in ('estatico', 'query', 'funcion', 'endpoint') then
            insert into rpt_tablero_filtro_origen (
                id_rpt_tablero_filtro,
                tipo_origen,
                endpoint,
                campo_valor,
                campo_etiqueta,
                parametros,
                activo
            ) values (
                v_id_filtro,
                v_tipo_origen,
                v_endpoint,
                'id',
                'descripcion',
                v_parametros_origen,
                true
            );
        end if;
    end loop;

    return (
        select item
        from jsonb_array_elements(tablero.dashboard_viewer_tableros(p_numero_credencial, v_id_tablero::text, null)) item
        limit 1
    );
end;
$$;

create or replace function tablero.dashboard_viewer_definicion(
    p_numero_credencial integer,
    p_id_tablero bigint
)
returns jsonb
language plpgsql
stable
as $$
declare
    v_tablero jsonb;
begin
    if not tablero.dashboard_viewer_usuario_tiene_acceso(p_numero_credencial, p_id_tablero) then
        raise exception 'El usuario no tiene acceso al tablero %', p_id_tablero;
    end if;

    select jsonb_build_object(
        'id', t.id,
        'title', t.nombre,
        'description', t.descripcion,
        'filters',
            coalesce((
                select jsonb_agg(
                    jsonb_build_object(
                        'id', f.clave,
                        'dashboardId', f.id_rpt_tablero,
                        'label', f.descripcion,
                        'type', f.tipo,
                        'order', f.orden,
                        'required', f.requerido,
                        'visible', f.visible,
                        'initialValue', f.valor_inicial,
                        'configuration', f.configuracion,
                        'hasOptionsSource', fo.id is not null
                    )
                    order by f.orden, f.id
                )
                from rpt_tablero_filtro f
                left join rpt_tablero_filtro_origen fo
                  on fo.id_rpt_tablero_filtro = f.id
                 and fo.activo
                where f.id_rpt_tablero = t.id
                  and f.activo
            ), '[]'::jsonb)
            || coalesce((
                select jsonb_agg(
                    jsonb_build_object(
                        'id', filtro_widget.id,
                        'dashboardId', filtro_widget.dashboard_id,
                        'label', filtro_widget.label,
                        'type', filtro_widget.tipo_filtro,
                        'order', filtro_widget.orden,
                        'required', filtro_widget.requerido,
                        'visible', true,
                        'initialValue', filtro_widget.valor_default,
                        'configuration', filtro_widget.configuracion,
                        'hasOptionsSource', filtro_widget.tiene_origen_opciones
                    )
                    order by filtro_widget.orden, filtro_widget.id
                )
                from (
                    select distinct on (p.nombre)
                        p.nombre as id,
                        t.id as dashboard_id,
                        coalesce(nullif(p.etiqueta, ''), p.nombre) as label,
                        case
                            when coalesce(nullif(p.control, ''), nullif(p.tipo_control, ''), p.tipo) in ('select', 'multi-select') then coalesce(nullif(p.control, ''), nullif(p.tipo_control, ''), p.tipo)
                            when coalesce(nullif(p.tipo, ''), nullif(p.tipo_dato, ''), 'text') in ('integer', 'decimal', 'number') then 'number'
                            when coalesce(nullif(p.tipo, ''), nullif(p.tipo_dato, ''), 'text') = 'boolean' then 'boolean'
                            when coalesce(nullif(p.tipo, ''), nullif(p.tipo_dato, ''), 'text') = 'date-range' then 'date-range'
                            when coalesce(nullif(p.tipo, ''), nullif(p.tipo_dato, ''), 'text') = 'date' then 'date'
                            else 'text'
                        end as tipo_filtro,
                        1000 + coalesce(p.orden, 0) as orden,
                        coalesce(p.requerido, false) as requerido,
                        p.valor_default,
                        coalesce(p.configuracion, '{}'::jsonb)
                            || jsonb_build_object(
                                'source', 'widget_parametro',
                                'parameterName', p.nombre
                            ) as configuracion,
                        coalesce(nullif(p.control, ''), nullif(p.tipo_control, ''), p.tipo) in ('select', 'multi-select')
                            and coalesce(
                                nullif(p.configuracion ->> 'consultaOpciones', ''),
                                nullif(p.configuracion ->> 'queryOpciones', ''),
                                nullif(p.configuracion ->> 'optionsQuery', '')
                            ) is not null as tiene_origen_opciones,
                        tw.orden as orden_widget,
                        p.orden as orden_parametro,
                        tw.id as id_tablero_widget,
                        p.id as id_parametro
                    from rpt_tablero_widget tw
                    join rpt_widget w
                      on w.id = tw.id_rpt_widget
                     and w.activo
                    join lateral (
                        select v0.*
                        from rpt_widget_version v0
                        where v0.id_rpt_widget = w.id
                          and v0.estado = 'publicado'
                          and (
                              tw.id_rpt_widget_version is null
                              or tw.id_rpt_widget_version = v0.id
                          )
                        order by case when tw.id_rpt_widget_version = v0.id then 0 else 1 end,
                                 v0.numero_version desc
                        limit 1
                    ) v on true
                    join rpt_widget_parametro p
                      on p.id_rpt_widget_version = v.id
                     and p.activo
                    where tw.id_rpt_tablero = t.id
                      and tw.activo
                      and p.nombre is not null
                      and p.nombre <> ''
                      and not exists (
                          select 1
                          from rpt_tablero_filtro f_existente
                          where f_existente.id_rpt_tablero = t.id
                            and f_existente.clave = p.nombre
                            and f_existente.activo
                      )
                    order by p.nombre, tw.orden, p.orden, tw.id, p.id
                ) filtro_widget
            ), '[]'::jsonb),
        'widgets', coalesce((
            select jsonb_agg(
                jsonb_build_object(
                    'id', tw.id,
                    'dashboardId', tw.id_rpt_tablero,
                    'type', coalesce(
                        tw.configuracion ->> 'tipo',
                        tw.configuracion ->> 'type',
                        v.visualizacion ->> 'tipo',
                        v.visualizacion ->> 'tipoVisualizacion',
                        v.tipo_visualizacion,
                        'card'
                    ),
                    'title', coalesce(
                        tw.configuracion ->> 'titulo',
                        tw.configuracion ->> 'title',
                        v.visualizacion ->> 'titulo',
                        v.visualizacion ->> 'title',
                        w.nombre,
                        'Widget ' || tw.id::text
                    ),
                    'layout', tw.layout,
                    'configuration', coalesce(v.visualizacion, '{}'::jsonb)
                        || coalesce(v.configuracion, '{}'::jsonb)
                        || coalesce(tw.configuracion, '{}'::jsonb)
                        || jsonb_build_object(
                            'idWidget', w.id,
                            'idWidgetVersion', v.id,
                            'codigo', w.codigo
                        ),
                    'interactionsEnabled', true,
                    'exportEnabled', true,
                    'fullscreenEnabled', true,
                    'cacheSeconds', coalesce(nullif(tw.configuracion ->> 'cacheSeconds', '')::integer, 0),
                    'individualLoad', coalesce(nullif(tw.configuracion ->> 'individualLoad', '')::boolean, false),
                    'acceptedFilters', coalesce((
                        select jsonb_agg(
                            jsonb_build_object(
                                'filterId', p.nombre,
                                'parameterName', p.nombre,
                                'required', p.requerido,
                                'autoRefresh', true,
                                'configuration', p.configuracion
                            )
                            order by p.orden, p.id
                        )
                        from rpt_widget_parametro p
                        where p.id_rpt_widget_version = v.id
                          and p.activo
                    ), '[]'::jsonb)
                )
                order by tw.orden, tw.id
            )
            from rpt_tablero_widget tw
            join rpt_widget w
              on w.id = tw.id_rpt_widget
             and w.activo
            join lateral (
                select v0.*
                from rpt_widget_version v0
                where v0.id_rpt_widget = w.id
                  and v0.estado = 'publicado'
                  and (
                      tw.id_rpt_widget_version is null
                      or tw.id_rpt_widget_version = v0.id
                  )
                order by case when tw.id_rpt_widget_version = v0.id then 0 else 1 end,
                         v0.numero_version desc
                limit 1
            ) v on true
            where tw.id_rpt_tablero = t.id
              and tw.activo
        ), '[]'::jsonb),
        'interactions', coalesce((
            select jsonb_agg(
                jsonb_build_object(
                    'id', i.id,
                    'sourceWidgetId', i.id_widget_origen,
                    'targetWidgetId', i.id_widget_destino,
                    'event', i.evento,
                    'action', i.accion,
                    'sourceField', i.campo_origen,
                    'targetFilterId', i.clave_filtro_destino,
                    'configuration', i.configuracion,
                    'order', i.orden
                )
                order by i.orden, i.id
            )
            from rpt_tablero_interaccion i
            where i.id_rpt_tablero = t.id
              and i.activo
        ), '[]'::jsonb)
    )
    into v_tablero
    from rpt_tablero t
    where t.id = p_id_tablero
      and t.activo
      and coalesce(t.widget, false);

    if v_tablero is null then
        raise exception 'Tablero % inexistente o inactivo', p_id_tablero;
    end if;

    return v_tablero;
end;
$$;

create or replace function tablero.dashboard_viewer_filtro_opciones(
    p_numero_credencial integer,
    p_id_tablero bigint,
    p_filter_id text,
    p_dependent_filters jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
volatile
as $$
declare
    v_origen record;
    v_parametro record;
    v_funcion text;
    v_query text;
    v_resultado jsonb;
begin
    if not tablero.dashboard_viewer_usuario_tiene_acceso(p_numero_credencial, p_id_tablero) then
        raise exception 'El usuario no tiene acceso al tablero %', p_id_tablero;
    end if;

    perform 1
    from rpt_tablero t
    where t.id = p_id_tablero
      and t.activo
      and coalesce(t.widget, false);

    if not found then
        raise exception 'Tablero % inexistente, inactivo o no corresponde al motor de widgets', p_id_tablero;
    end if;

    select
        f.id,
        f.configuracion,
        fo.tipo_origen,
        fo.endpoint,
        coalesce(fo.campo_valor, 'id') as campo_valor,
        coalesce(fo.campo_etiqueta, 'descripcion') as campo_etiqueta,
        fo.parametros
    into v_origen
    from rpt_tablero_filtro f
    left join rpt_tablero_filtro_origen fo
      on fo.id_rpt_tablero_filtro = f.id
     and fo.activo
    where f.id_rpt_tablero = p_id_tablero
      and f.clave = p_filter_id
      and f.activo;

    if v_origen.id is null then
        select
            p.id,
            p.configuracion,
            coalesce(nullif(p.control, ''), nullif(p.tipo_control, ''), p.tipo) as control
        into v_parametro
        from rpt_tablero_widget tw
        join rpt_widget w
          on w.id = tw.id_rpt_widget
         and w.activo
        join lateral (
            select v0.*
            from rpt_widget_version v0
            where v0.id_rpt_widget = w.id
              and v0.estado = 'publicado'
              and (
                  tw.id_rpt_widget_version is null
                  or tw.id_rpt_widget_version = v0.id
              )
            order by case when tw.id_rpt_widget_version = v0.id then 0 else 1 end,
                     v0.numero_version desc
            limit 1
        ) v on true
        join rpt_widget_parametro p
          on p.id_rpt_widget_version = v.id
         and p.activo
        where tw.id_rpt_tablero = p_id_tablero
          and tw.activo
          and p.nombre = p_filter_id
        order by tw.orden, p.orden, tw.id, p.id
        limit 1;

        if v_parametro.id is null then
            raise exception 'Filtro % no pertenece al tablero %', p_filter_id, p_id_tablero;
        end if;

        if v_parametro.control not in ('select', 'multi-select') then
            return '[]'::jsonb;
        end if;

        if coalesce(v_parametro.configuracion -> 'options', v_parametro.configuracion -> 'opciones') is not null then
            return coalesce(v_parametro.configuracion -> 'options', v_parametro.configuracion -> 'opciones', '[]'::jsonb);
        end if;

        v_query := btrim(coalesce(
            nullif(v_parametro.configuracion ->> 'consultaOpciones', ''),
            nullif(v_parametro.configuracion ->> 'queryOpciones', ''),
            nullif(v_parametro.configuracion ->> 'optionsQuery', '')
        ));

        if v_query is null or v_query = '' then
            return '[]'::jsonb;
        end if;

        v_query := regexp_replace(v_query, '^[[:space:]]+|[[:space:]]+$', '', 'g');

        if right(v_query, 1) = ';' then
            v_query := left(v_query, length(v_query) - 1);
        end if;

        if position(';' in v_query) > 0 then
            raise exception 'El query de opciones del filtro % no puede contener multiples sentencias', p_filter_id;
        end if;

        if v_query !~* '^[[:space:]]*(select|with)([[:space:]]|$)' then
            raise exception 'El query de opciones del filtro % debe iniciar con SELECT o WITH', p_filter_id;
        end if;

        if v_query ~* '\b(insert|update|delete|merge|drop|alter|truncate|create|grant|revoke|call|copy|execute|do)\b' then
            raise exception 'El query de opciones del filtro % contiene una instruccion no permitida', p_filter_id;
        end if;

        execute format(
            'select coalesce(jsonb_agg(jsonb_build_object(''value'', opcion_value, ''label'', opcion_label::text)), ''[]''::jsonb) from (%s) opciones(opcion_value, opcion_label)',
            v_query
        )
        into v_resultado;

        return coalesce(v_resultado, '[]'::jsonb);
    end if;

    if v_origen.tipo_origen is null then
        return coalesce(v_origen.configuracion -> 'options', v_origen.configuracion -> 'opciones', '[]'::jsonb);
    end if;

    if v_origen.tipo_origen = 'estatico' then
        return coalesce(v_origen.parametros -> 'options', v_origen.parametros -> 'opciones', v_origen.configuracion -> 'options', v_origen.configuracion -> 'opciones', '[]'::jsonb);
    end if;

    if v_origen.tipo_origen = 'endpoint' then
        return jsonb_build_object(
            'type', 'endpoint',
            'endpoint', v_origen.endpoint,
            'options', '[]'::jsonb
        );
    end if;

    if v_origen.tipo_origen = 'query' then
        v_query := btrim(coalesce(
            nullif(v_origen.parametros ->> 'consultaOpciones', ''),
            nullif(v_origen.parametros ->> 'queryOpciones', ''),
            nullif(v_origen.parametros ->> 'optionsQuery', '')
        ));

        if v_query is null or v_query = '' then
            return '[]'::jsonb;
        end if;

        v_query := regexp_replace(v_query, '^[[:space:]]+|[[:space:]]+$', '', 'g');

        if right(v_query, 1) = ';' then
            v_query := left(v_query, length(v_query) - 1);
        end if;

        if position(';' in v_query) > 0 then
            raise exception 'El query de opciones del filtro % no puede contener multiples sentencias', p_filter_id;
        end if;

        if v_query !~* '^[[:space:]]*(select|with)([[:space:]]|$)' then
            raise exception 'El query de opciones del filtro % debe iniciar con SELECT o WITH', p_filter_id;
        end if;

        if v_query ~* '\b(insert|update|delete|merge|drop|alter|truncate|create|grant|revoke|call|copy|execute|do)\b' then
            raise exception 'El query de opciones del filtro % contiene una instruccion no permitida', p_filter_id;
        end if;

        execute format(
            'select coalesce(jsonb_agg(jsonb_build_object(''value'', opciones.%I, ''label'', opciones.%I::text)), ''[]''::jsonb) from (%s) opciones',
            v_origen.campo_valor,
            v_origen.campo_etiqueta,
            v_query
        )
        into v_resultado;

        return coalesce(v_resultado, '[]'::jsonb);
    end if;

    v_funcion := coalesce(v_origen.parametros ->> 'funcion_opciones', v_origen.parametros ->> 'optionsFunction');

    if not tablero.dashboard_viewer_funcion_valida(v_funcion) then
        raise exception 'No existe una funcion de opciones valida para el filtro %', p_filter_id;
    end if;

    execute format('select %s($1, $2, $3, $4)::jsonb', v_funcion)
       into v_resultado
       using p_numero_credencial, p_id_tablero, p_filter_id, coalesce(p_dependent_filters, '{}'::jsonb);

    return coalesce(v_resultado, '[]'::jsonb);
end;
$$;

create or replace function tablero.dashboard_viewer_widgets_query(
    p_numero_credencial integer,
    p_id_tablero bigint,
    p_request jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
volatile
as $$
declare
    v_widget record;
    v_widget_ids jsonb := coalesce(p_request -> 'widgetIds', '[]'::jsonb);
    v_filters jsonb := coalesce(p_request -> 'filters', '{}'::jsonb);
    v_widget_filters jsonb;
    v_resultado jsonb;
    v_widgets jsonb := '[]'::jsonb;
    v_funcion text;
    v_error text;
    v_filtro text;
begin
    if not tablero.dashboard_viewer_usuario_tiene_acceso(p_numero_credencial, p_id_tablero) then
        raise exception 'El usuario no tiene acceso al tablero %', p_id_tablero;
    end if;

    perform 1
    from rpt_tablero t
    where t.id = p_id_tablero
      and t.activo
      and coalesce(t.widget, false);

    if not found then
        raise exception 'Tablero % inexistente o inactivo', p_id_tablero;
    end if;

    for v_filtro in
        select key
        from jsonb_object_keys(v_filters) key
    loop
        perform 1
        from rpt_tablero_filtro f
        where f.id_rpt_tablero = p_id_tablero
          and f.clave = v_filtro
          and f.activo;

        if not found then
            perform 1
            from rpt_tablero_widget tw
            join rpt_widget w
              on w.id = tw.id_rpt_widget
             and w.activo
            join lateral (
                select v0.*
                from rpt_widget_version v0
                where v0.id_rpt_widget = w.id
                  and v0.estado = 'publicado'
                  and (
                      tw.id_rpt_widget_version is null
                      or tw.id_rpt_widget_version = v0.id
                  )
                order by case when tw.id_rpt_widget_version = v0.id then 0 else 1 end,
                         v0.numero_version desc
                limit 1
            ) v on true
            join rpt_widget_parametro p
              on p.id_rpt_widget_version = v.id
             and p.activo
            where tw.id_rpt_tablero = p_id_tablero
              and tw.activo
              and p.nombre = v_filtro;

            if not found then
                raise exception 'Filtro % no pertenece al tablero %', v_filtro, p_id_tablero;
            end if;
        end if;
    end loop;

    for v_widget in
        select d.*
        from rpt_tablero_detalle d
        where d.id_rpt_tablero = p_id_tablero
          and (
              jsonb_array_length(v_widget_ids) = 0
              or d.id in (
                  select value::text::bigint
                  from jsonb_array_elements(v_widget_ids) value
              )
          )
        order by d.id
    loop
        begin
            select coalesce(jsonb_object_agg(f.clave, v_filters -> f.clave), '{}'::jsonb)
            into v_widget_filters
            from rpt_tablero_detalle_filtro df
            join rpt_tablero_filtro f
              on f.id = df.id_rpt_tablero_filtro
             and f.activo
            where df.id_rpt_tablero_detalle = v_widget.id
              and v_filters ? f.clave;

            v_funcion := coalesce(v_widget.configuracion ->> 'funcion_datos', v_widget.configuracion ->> 'dataFunction');

            if not tablero.dashboard_viewer_funcion_valida(v_funcion) then
                raise exception 'Widget % no tiene funcion_datos valida', v_widget.id;
            end if;

            execute format('select %s($1, $2, $3, $4)::jsonb', v_funcion)
               into v_resultado
               using p_numero_credencial, p_id_tablero, v_widget.id, coalesce(v_widget_filters, '{}'::jsonb);

            v_widgets := v_widgets || jsonb_build_array(jsonb_build_object(
                'widgetId', v_widget.id,
                'success', true,
                'executionTimeMs', null,
                'data', coalesce(v_resultado, '{}'::jsonb),
                'error', null
            ));
        exception
            when others then
                get stacked diagnostics v_error = message_text;
                v_widgets := v_widgets || jsonb_build_array(jsonb_build_object(
                    'widgetId', v_widget.id,
                    'success', false,
                    'executionTimeMs', null,
                    'data', '{}'::jsonb,
                    'error', v_error
                ));
        end;
    end loop;

    return jsonb_build_object(
        'dashboardId', p_id_tablero,
        'widgets', v_widgets
    );
end;
$$;

create or replace function tablero.dashboard_viewer_widget_definiciones(
    p_numero_credencial integer,
    p_id_tablero bigint,
    p_request jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
stable
as $$
declare
    v_widget_ids jsonb := coalesce(p_request -> 'widgetIds', '[]'::jsonb);
begin
    if not tablero.dashboard_viewer_usuario_tiene_acceso(p_numero_credencial, p_id_tablero) then
        raise exception 'El usuario no tiene acceso al tablero %', p_id_tablero;
    end if;

    perform 1
    from rpt_tablero t
    where t.id = p_id_tablero
      and t.activo
      and coalesce(t.widget, false);

    if not found then
        raise exception 'Tablero % inexistente o inactivo', p_id_tablero;
    end if;

    return coalesce((
        select jsonb_agg(
            jsonb_build_object(
                'id', tw.id,
                'idRptTablero', tw.id_rpt_tablero,
                'idWidget', w.id,
                'idWidgetVersion', v.id,
                'codigo', w.codigo,
                'nombre', w.nombre,
                'sql', v.consulta_sql,
                'visualizacion', coalesce(v.visualizacion, '{}'::jsonb)
                    || jsonb_build_object('tipo', coalesce(v.visualizacion ->> 'tipo', v.tipo_visualizacion, 'table')),
                'configuracion', coalesce(v.configuracion, '{}'::jsonb) || coalesce(tw.configuracion, '{}'::jsonb),
                'layout', coalesce(tw.layout, '{}'::jsonb),
                'orden', tw.orden,
                'parametros', coalesce((
                    select jsonb_agg(
                        jsonb_build_object(
                            'nombre', p.nombre,
                            'tipo', p.tipo,
                            'requerido', p.requerido,
                            'valorDefault', p.valor_default,
                            'configuracion', p.configuracion,
                            'orden', p.orden
                        )
                        order by p.orden, p.id
                    )
                    from rpt_widget_parametro p
                    where p.id_rpt_widget_version = v.id
                      and p.activo
                ), '[]'::jsonb),
                'columnas', coalesce((
                    select jsonb_agg(
                        jsonb_build_object(
                            'nombre', c.nombre,
                            'etiqueta', c.etiqueta,
                            'rolSemantico', c.rol_semantico,
                            'formato', c.formato,
                            'orden', c.orden
                        )
                        order by c.orden, c.id
                    )
                    from rpt_widget_columna c
                    where c.id_rpt_widget_version = v.id
                      and c.activo
                ), '[]'::jsonb)
            )
            order by tw.orden, tw.id
        )
        from rpt_tablero_widget tw
        join rpt_widget w
          on w.id = tw.id_rpt_widget
         and w.activo
        join lateral (
            select v0.*
            from rpt_widget_version v0
            where v0.id_rpt_widget = w.id
              and v0.estado = 'publicado'
              and (
                  tw.id_rpt_widget_version is null
                  or tw.id_rpt_widget_version = v0.id
              )
            order by case when tw.id_rpt_widget_version = v0.id then 0 else 1 end,
                     v0.numero_version desc
            limit 1
        ) v on true
        where tw.id_rpt_tablero = p_id_tablero
          and tw.activo
          and (
              jsonb_array_length(v_widget_ids) = 0
              or tw.id in (
                  select value::text::bigint
                  from jsonb_array_elements(v_widget_ids) value
              )
          )
    ), '[]'::jsonb);
end;
$$;

create or replace function tablero.dashboard_viewer_widget_refresh(
    p_numero_credencial integer,
    p_id_tablero bigint,
    p_widget_id bigint,
    p_filters jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
volatile
as $$
declare
    v_response jsonb;
begin
    v_response := tablero.dashboard_viewer_widgets_query(
        p_numero_credencial,
        p_id_tablero,
        jsonb_build_object(
            'widgetIds', jsonb_build_array(p_widget_id),
            'filters', coalesce(p_filters, '{}'::jsonb)
        )
    );

    return coalesce(v_response -> 'widgets' -> 0, '{}'::jsonb);
end;
$$;

comment on function tablero.dashboard_viewer_funcion_valida(text) is
'Valida nombres schema.funcion configurados para ejecutar widgets y opciones de filtros.';

comment on function tablero.dashboard_viewer_usuario_tiene_acceso(integer, bigint) is
'Punto de extension para validar acceso de usuario a tableros dinamicos.';

comment on function tablero.dashboard_viewer_catalogo(integer) is
'Devuelve catalogo de tableros dinamicos activos disponibles para el usuario.';

comment on function tablero.dashboard_viewer_tableros(integer, text, boolean) is
'Devuelve catalogo administrativo de rpt_tablero para creacion, edicion y asignacion de widgets.';

comment on function tablero.dashboard_viewer_tablero_guardar(integer, bigint, text, text, integer, boolean, jsonb) is
'Crea o actualiza registros de rpt_tablero y sus filtros globales usados por widgets.';

comment on function tablero.dashboard_viewer_definicion(integer, bigint) is
'Devuelve definicion de tablero dinamico para DashboardViewer.';

comment on function tablero.dashboard_viewer_filtro_opciones(integer, bigint, text, jsonb) is
'Devuelve opciones de filtro para DashboardViewer.';

comment on function tablero.dashboard_viewer_widgets_query(integer, bigint, jsonb) is
'Ejecuta widgets solicitados del DashboardViewer y encapsula errores por widget.';

comment on function tablero.dashboard_viewer_widget_definiciones(integer, bigint, jsonb) is
'Devuelve widgets publicados asignados directamente a rpt_tablero para ejecucion segura en API.';

comment on function tablero.dashboard_viewer_widget_refresh(integer, bigint, bigint, jsonb) is
'Refresca un widget individual del DashboardViewer.';
