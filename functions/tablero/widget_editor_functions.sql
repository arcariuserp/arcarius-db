-- Arcarius SI Tablero - Widget Editor
-- Script de funciones usadas por com.arcariuserp.v10.tablero.WidgetEditorRepository
--
-- Ejecutar despues de crear las tablas:
--   rpt_widget
--   rpt_widget_version
--   rpt_widget_parametro
--   rpt_widget_columna
--   rpt_widget_interaccion
--   rpt_tablero_detalle_widget
--   rpt_widget_plantilla
--
-- Endpoints/backend que dependen de estas funciones:
--   select tablero.widget_editor_catalogo(?, ?::jsonb)
--   select tablero.widget_editor_carga(?, ?)
--   select tablero.widget_editor_guardar_borrador(?, ?::jsonb)
--   select tablero.widget_editor_publicar(?, ?, ?, ?)
--   select tablero.widget_editor_asignar(?, ?::jsonb)
--   select tablero.widget_editor_versiones(?, ?)
--   select tablero.widget_editor_plantillas(?)

begin;

create schema if not exists tablero;

create or replace function tablero.widget_editor_next_version(_id_rpt_widget bigint)
returns integer
language sql
stable
as $$
    select coalesce(max(numero_version), 0) + 1
    from rpt_widget_version
    where id_rpt_widget = _id_rpt_widget;
$$;

create or replace function tablero.widget_editor_catalogo(
    _id_rh_empleado integer,
    _filtros jsonb default '{}'::jsonb
)
returns jsonb
language sql
stable
as $$
    select coalesce(jsonb_agg(row_to_json(src)::jsonb order by src.nombre), '[]'::jsonb)
    from (
        select
            w.id,
            w.codigo,
            w.nombre,
            w.descripcion,
            w.modulo,
            w.etiquetas,
            w.activo,
            w.fecha_actualizacion,
            (
                select v.id
                from rpt_widget_version v
                where v.id_rpt_widget = w.id
                  and v.estado = 'borrador'
                order by v.numero_version desc
                limit 1
            ) as id_version_borrador,
            (
                select v.id
                from rpt_widget_version v
                where v.id_rpt_widget = w.id
                  and v.estado = 'publicado'
                order by v.numero_version desc
                limit 1
            ) as id_version_publicada
        from rpt_widget w
        where (nullif(_filtros->>'activo', '') is null or w.activo = (_filtros->>'activo')::boolean)
          and (
              coalesce(_filtros->>'busqueda', '') = ''
              or lower(w.nombre || ' ' || w.codigo || ' ' || coalesce(w.descripcion, ''))
                 like '%' || lower(_filtros->>'busqueda') || '%'
          )
          and (coalesce(_filtros->>'modulo', '') = '' or w.modulo = _filtros->>'modulo')
    ) src;
$$;

create or replace function tablero.widget_editor_carga(
    _id_rh_empleado integer,
    _id_rpt_widget bigint
)
returns jsonb
language sql
stable
as $$
    select coalesce((
        select jsonb_build_object(
            'widget', jsonb_build_object(
                'id', w.id,
                'codigo', w.codigo,
                'nombre', w.nombre,
                'descripcion', w.descripcion,
                'modulo', w.modulo,
                'etiquetas', w.etiquetas,
                'activo', w.activo,
                'fecha_actualizacion', w.fecha_actualizacion
            ),
            'version', case
                when v.id is null then null
                else jsonb_build_object(
                    'id', v.id,
                    'id_rpt_widget', v.id_rpt_widget,
                    'numero_version', v.numero_version,
                    'estado', v.estado,
                    'consulta_sql', v.consulta_sql,
                    'visualizacion', v.visualizacion,
                    'configuracion', v.configuracion,
                    'observaciones', v.observaciones,
                    'fecha_registro', v.fecha_registro,
                    'fecha_publicacion', v.fecha_publicacion
                )
            end,
            'parametros', coalesce((
                select jsonb_agg(
                    jsonb_build_object(
                        'id', p.id,
                        'clave', coalesce(p.clave, p.nombre),
                        'nombre', p.nombre,
                        'etiqueta', p.etiqueta,
                        'tipo', p.tipo,
                        'tipoDato', coalesce(p.tipo_dato, p.tipo),
                        'control', p.control,
                        'tipoControl', coalesce(p.tipo_control, p.control),
                        'requerido', p.requerido,
                        'valorDefault', p.valor_default,
                        'configuracion', p.configuracion,
                        'orden', p.orden,
                        'activo', p.activo
                    )
                    order by p.orden, p.id
                )
                from rpt_widget_parametro p
                where p.id_rpt_widget_version = v.id
            ), '[]'::jsonb),
            'columnas', coalesce((
                select jsonb_agg(
                    jsonb_build_object(
                        'id', c.id,
                        'nombre', c.nombre,
                        'etiqueta', c.etiqueta,
                        'tipoJdbc', c.tipo_jdbc,
                        'tipoBaseDatos', c.tipo_base_datos,
                        'claseJava', c.clase_java,
                        'rolSemantico', c.rol_semantico,
                        'formato', c.formato,
                        'configuracion', c.configuracion,
                        'orden', c.orden,
                        'activo', c.activo
                    )
                    order by c.orden, c.id
                )
                from rpt_widget_columna c
                where c.id_rpt_widget_version = v.id
            ), '[]'::jsonb),
            'interacciones', coalesce((
                select jsonb_agg(
                    jsonb_build_object(
                        'id', i.id,
                        'evento', i.evento,
                        'accion', i.accion,
                        'campoOrigen', i.campo_origen,
                        'destinoTipo', i.destino_tipo,
                        'destino', i.destino,
                        'configuracion', i.configuracion,
                        'orden', i.orden,
                        'activo', i.activo
                    )
                    order by i.orden, i.id
                )
                from rpt_widget_interaccion i
                where i.id_rpt_widget_version = v.id
            ), '[]'::jsonb)
        )
        from rpt_widget w
        left join lateral (
            select v0.*
            from rpt_widget_version v0
            where v0.id_rpt_widget = w.id
            order by case when v0.estado = 'borrador' then 0 else 1 end, v0.numero_version desc
            limit 1
        ) v on true
        where w.id = _id_rpt_widget
    ), '{}'::jsonb);
$$;

create or replace function tablero.widget_editor_guardar_borrador(
    _id_rh_empleado integer,
    _payload jsonb
)
returns jsonb
language plpgsql
as $$
declare
    _id_widget bigint;
    _id_version bigint;
    _version integer;
    _item jsonb;
begin
    _id_widget := nullif(_payload->>'idWidget', '')::bigint;
    if _id_widget is not null and _id_widget <= 0 then
        _id_widget := null;
    end if;

    if _id_widget is null then
        insert into rpt_widget(
            codigo,
            nombre,
            descripcion,
            modulo,
            etiquetas,
            activo,
            id_rh_empleado_creacion
        )
        values (
            coalesce(nullif(_payload->>'codigo', ''), 'widget_' || replace(extract(epoch from clock_timestamp())::text, '.', '')),
            coalesce(nullif(_payload->>'nombre', ''), 'Widget sin nombre'),
            nullif(_payload->>'descripcion', ''),
            nullif(_payload->>'modulo', ''),
            coalesce(_payload->'etiquetas', '[]'::jsonb),
            coalesce(nullif(_payload->>'activo', '')::boolean, true),
            _id_rh_empleado
        )
        returning id into _id_widget;
    else
        update rpt_widget
        set codigo = coalesce(nullif(_payload->>'codigo', ''), codigo),
            nombre = coalesce(nullif(_payload->>'nombre', ''), nombre),
            descripcion = nullif(_payload->>'descripcion', ''),
            modulo = nullif(_payload->>'modulo', ''),
            etiquetas = coalesce(_payload->'etiquetas', etiquetas),
            activo = coalesce(nullif(_payload->>'activo', '')::boolean, activo),
            fecha_actualizacion = now()
        where id = _id_widget;

        if not found then
            raise exception 'No se encontro el widget %', _id_widget;
        end if;
    end if;

    select id
    into _id_version
    from rpt_widget_version
    where id_rpt_widget = _id_widget
      and estado = 'borrador'
    order by numero_version desc
    limit 1;

    if _id_version is null then
        _version := tablero.widget_editor_next_version(_id_widget);

        insert into rpt_widget_version(
            id_rpt_widget,
            numero_version,
            estado,
            consulta_sql,
            tipo_visualizacion,
            visualizacion,
            configuracion,
            observaciones,
            id_rh_empleado_creacion
        )
        values (
            _id_widget,
            _version,
            'borrador',
            coalesce(_payload->>'sql', ''),
            coalesce(
                nullif(_payload->'visualizacion'->>'tipo', ''),
                nullif(_payload->'visualizacion'->>'tipoVisualizacion', ''),
                nullif(_payload->>'tipoVisualizacion', ''),
                nullif(_payload->>'tipo_visualizacion', ''),
                'table'
            ),
            coalesce(_payload->'visualizacion', '{}'::jsonb),
            coalesce(_payload->'configuracion', '{}'::jsonb),
            nullif(_payload->>'observaciones', ''),
            _id_rh_empleado
        )
        returning id into _id_version;
    else
        update rpt_widget_version
        set consulta_sql = coalesce(_payload->>'sql', consulta_sql),
            tipo_visualizacion = coalesce(
                nullif(_payload->'visualizacion'->>'tipo', ''),
                nullif(_payload->'visualizacion'->>'tipoVisualizacion', ''),
                nullif(_payload->>'tipoVisualizacion', ''),
                nullif(_payload->>'tipo_visualizacion', ''),
                tipo_visualizacion
            ),
            visualizacion = coalesce(_payload->'visualizacion', visualizacion),
            configuracion = coalesce(_payload->'configuracion', configuracion),
            observaciones = nullif(_payload->>'observaciones', '')
        where id = _id_version;
    end if;

    delete from rpt_widget_parametro
    where id_rpt_widget_version = _id_version;

    for _item in
        select *
        from jsonb_array_elements(coalesce(_payload->'parametros', '[]'::jsonb))
    loop
        insert into rpt_widget_parametro(
            id_rpt_widget_version,
            clave,
            nombre,
            etiqueta,
            tipo,
            tipo_dato,
            control,
            tipo_control,
            requerido,
            valor_default,
            configuracion,
            orden,
            activo
        )
        values (
            _id_version,
            coalesce(nullif(_item->>'clave', ''), nullif(_item->>'nombre', '')),
            nullif(_item->>'nombre', ''),
            coalesce(nullif(_item->>'etiqueta', ''), nullif(_item->>'nombre', '')),
            coalesce(nullif(_item->>'tipo', ''), 'text'),
            coalesce(nullif(_item->>'tipoDato', ''), nullif(_item->>'tipo_dato', ''), nullif(_item->>'tipo', ''), 'text'),
            coalesce(nullif(_item->>'control', ''), 'text'),
            coalesce(nullif(_item->>'tipoControl', ''), nullif(_item->>'tipo_control', ''), nullif(_item->>'control', ''), 'text'),
            coalesce(nullif(_item->>'requerido', '')::boolean, false),
            coalesce(_item->'valorDefault', _item->'valor_default'),
            coalesce(_item->'configuracion', '{}'::jsonb),
            coalesce(nullif(_item->>'orden', '')::integer, 0),
            coalesce(nullif(_item->>'activo', '')::boolean, true)
        );
    end loop;

    delete from rpt_widget_columna
    where id_rpt_widget_version = _id_version;

    for _item in
        select *
        from jsonb_array_elements(coalesce(_payload->'columnas', '[]'::jsonb))
    loop
        insert into rpt_widget_columna(
            id_rpt_widget_version,
            nombre,
            etiqueta,
            tipo_jdbc,
            tipo_base_datos,
            clase_java,
            rol_semantico,
            formato,
            configuracion,
            orden,
            activo
        )
        values (
            _id_version,
            nullif(_item->>'nombre', ''),
            nullif(_item->>'etiqueta', ''),
            nullif(coalesce(_item->>'tipoJdbc', _item->>'tipo_jdbc'), '')::integer,
            nullif(coalesce(_item->>'tipoBaseDatos', _item->>'tipo_base_datos'), ''),
            nullif(coalesce(_item->>'claseJava', _item->>'clase_java'), ''),
            case lower(coalesce(nullif(coalesce(_item->>'rolSemantico', _item->>'rol_semantico'), ''), 'dimension'))
                when 'dimension' then 'dimension'
                when 'categoria' then 'dimension'
                when 'category' then 'dimension'
                when 'medida' then 'medida'
                when 'measure' then 'medida'
                when 'metric' then 'medida'
                when 'serie' then 'serie'
                when 'series' then 'serie'
                when 'fecha' then 'fecha'
                when 'date' then 'fecha'
                when 'datetime' then 'fecha'
                when 'date_time' then 'fecha'
                when 'valor' then 'valor'
                when 'value' then 'valor'
                when 'link' then 'link'
                when 'texto' then 'texto'
                when 'text' then 'texto'
                when 'label' then 'texto'
                else 'dimension'
            end,
            nullif(_item->>'formato', ''),
            coalesce(_item->'configuracion', '{}'::jsonb),
            coalesce(nullif(_item->>'orden', '')::integer, 0),
            coalesce(nullif(_item->>'activo', '')::boolean, true)
        );
    end loop;

    delete from rpt_widget_interaccion
    where id_rpt_widget_version = _id_version;

    for _item in
        select *
        from jsonb_array_elements(coalesce(_payload->'interacciones', '[]'::jsonb))
    loop
        insert into rpt_widget_interaccion(
            id_rpt_widget_version,
            evento,
            accion,
            campo_origen,
            destino_tipo,
            destino,
            configuracion,
            orden,
            activo
        )
        values (
            _id_version,
            coalesce(nullif(_item->>'evento', ''), 'pointClick'),
            coalesce(nullif(_item->>'accion', ''), 'filter'),
            nullif(coalesce(_item->>'campoOrigen', _item->>'campo_origen'), ''),
            nullif(coalesce(_item->>'destinoTipo', _item->>'destino_tipo'), ''),
            nullif(_item->>'destino', ''),
            coalesce(_item->'configuracion', '{}'::jsonb),
            coalesce(nullif(_item->>'orden', '')::integer, 0),
            coalesce(nullif(_item->>'activo', '')::boolean, true)
        );
    end loop;

    return tablero.widget_editor_carga(_id_rh_empleado, _id_widget);
end;
$$;

create or replace function tablero.widget_editor_publicar(
    _id_rh_empleado integer,
    _id_rpt_widget bigint,
    _id_rpt_widget_version bigint,
    _observaciones text default null
)
returns jsonb
language plpgsql
as $$
declare
    _estado varchar(20);
begin
    select estado
    into _estado
    from rpt_widget_version
    where id = _id_rpt_widget_version
      and id_rpt_widget = _id_rpt_widget;

    if not found then
        raise exception 'No se encontro la version del widget';
    end if;

    if _estado <> 'borrador' then
        raise exception 'Solo se puede publicar una version en borrador';
    end if;

    update rpt_widget_version
    set estado = 'archivado'
    where id_rpt_widget = _id_rpt_widget
      and estado = 'publicado';

    update rpt_widget_version
    set estado = 'publicado',
        observaciones = coalesce(_observaciones, observaciones),
        id_rh_empleado_publicacion = _id_rh_empleado,
        fecha_publicacion = now()
    where id = _id_rpt_widget_version;

    update rpt_widget
    set fecha_actualizacion = now()
    where id = _id_rpt_widget;

    return tablero.widget_editor_carga(_id_rh_empleado, _id_rpt_widget);
end;
$$;

create or replace function tablero.widget_editor_asignar(
    _id_rh_empleado integer,
    _payload jsonb
)
returns jsonb
language plpgsql
as $$
declare
    _id bigint;
    _id_tablero bigint;
    _id_tablero_detalle bigint;
    _id_widget bigint;
    _id_widget_version bigint;
begin
    _id_tablero := nullif(coalesce(_payload->>'idRptTablero', _payload->>'id_rpt_tablero', _payload->>'dashboardId'), '')::bigint;
    _id_tablero_detalle := nullif(coalesce(_payload->>'idRptTableroDetalle', _payload->>'id_rpt_tablero_detalle', _payload->>'widgetId'), '')::bigint;
    _id_widget := nullif(_payload->>'idWidget', '')::bigint;
    _id_widget_version := nullif(coalesce(_payload->>'idWidgetVersion', _payload->>'id_rpt_widget_version'), '')::bigint;

    if _id_tablero is not null and _id_tablero <= 0 then
        _id_tablero := null;
    end if;

    if _id_tablero_detalle is not null and _id_tablero_detalle <= 0 then
        _id_tablero_detalle := null;
    end if;

    if _id_widget_version is not null and _id_widget_version <= 0 then
        _id_widget_version := null;
    end if;

    if _id_tablero is null and _id_tablero_detalle is not null then
        select d.id_rpt_tablero
        into _id_tablero
        from rpt_tablero_detalle d
        where d.id = _id_tablero_detalle;
    end if;

    if _id_tablero is null or _id_tablero <= 0 then
        raise exception 'Debe indicar idRptTablero existente';
    end if;

    if _id_widget is null or _id_widget <= 0 then
        raise exception 'Debe indicar idWidget existente';
    end if;

    perform 1
    from rpt_tablero t
    where t.id = _id_tablero
      and t.activo
      and coalesce(t.widget, false);

    if not found then
        raise exception 'No existe rpt_tablero activo para widgets %', _id_tablero;
    end if;

    perform 1
    from rpt_widget w
    where w.id = _id_widget
      and w.activo;

    if not found then
        raise exception 'No existe rpt_widget activo %', _id_widget;
    end if;

    if _id_widget_version is null then
        select v.id
        into _id_widget_version
        from rpt_widget_version v
        where v.id_rpt_widget = _id_widget
          and v.estado = 'publicado'
        order by v.numero_version desc
        limit 1;
    else
        perform 1
        from rpt_widget_version v
        where v.id = _id_widget_version
          and v.id_rpt_widget = _id_widget
          and v.estado = 'publicado';

        if not found then
            raise exception 'La version % no esta publicada o no pertenece al widget %', _id_widget_version, _id_widget;
        end if;
    end if;

    if _id_widget_version is null then
        raise exception 'El widget % debe tener una version publicada antes de asignarse', _id_widget;
    end if;

    select t.id
    into _id
    from rpt_tablero_widget t
    where t.id_rpt_tablero = _id_tablero
      and t.id_rpt_widget = _id_widget
    order by t.id
    limit 1;

    if _id is null then
        insert into rpt_tablero_widget(
            id_rpt_tablero,
            id_rpt_widget,
            id_rpt_widget_version,
            layout,
            configuracion,
            orden,
            activo
        )
        values (
            _id_tablero,
            _id_widget,
            _id_widget_version,
            coalesce(_payload->'layout', '{}'::jsonb),
            coalesce(_payload->'configuracion', '{}'::jsonb),
            coalesce(nullif(_payload->>'orden', '')::integer, 0),
            coalesce(nullif(_payload->>'activo', '')::boolean, true)
        )
        returning id into _id;
    else
        update rpt_tablero_widget
        set id_rpt_widget_version = _id_widget_version,
            layout = coalesce(_payload->'layout', layout, '{}'::jsonb),
            configuracion = coalesce(_payload->'configuracion', configuracion, '{}'::jsonb),
            orden = coalesce(nullif(_payload->>'orden', '')::integer, orden, 0),
            activo = coalesce(nullif(_payload->>'activo', '')::boolean, activo, true)
        where id = _id;
    end if;

    return (
        select jsonb_build_object(
            'id', t.id,
            'idRptTablero', t.id_rpt_tablero,
            'idWidget', t.id_rpt_widget,
            'idWidgetVersion', t.id_rpt_widget_version,
            'layout', t.layout,
            'configuracion', t.configuracion,
            'orden', t.orden,
            'activo', t.activo,
            'fecha_registro', t.fecha_registro
        )
        from rpt_tablero_widget t
        where t.id = _id
    );
end;
$$;

create or replace function tablero.widget_editor_versiones(
    _id_rh_empleado integer,
    _id_rpt_widget bigint
)
returns jsonb
language sql
stable
as $$
    select coalesce(
        jsonb_agg(
            jsonb_build_object(
                'id', v.id,
                'id_rpt_widget', v.id_rpt_widget,
                'numero_version', v.numero_version,
                'estado', v.estado,
                'consulta_sql', v.consulta_sql,
                'visualizacion', v.visualizacion,
                'configuracion', v.configuracion,
                'observaciones', v.observaciones,
                'fecha_registro', v.fecha_registro,
                'fecha_publicacion', v.fecha_publicacion
            )
            order by v.numero_version desc
        ),
        '[]'::jsonb
    )
    from rpt_widget_version v
    where v.id_rpt_widget = _id_rpt_widget;
$$;

create or replace function tablero.widget_editor_plantillas(_id_rh_empleado integer)
returns jsonb
language sql
stable
as $$
    select coalesce(
        jsonb_agg(
            jsonb_build_object(
                'id', p.id,
                'codigo', p.codigo,
                'nombre', p.nombre,
                'descripcion', p.descripcion,
                'tipoVisualizacion', p.tipo_visualizacion,
                'configuracion', p.configuracion,
                'activo', p.activo,
                'orden', p.orden
            )
            order by p.orden, p.nombre
        ),
        '[]'::jsonb
    )
    from rpt_widget_plantilla p
    where p.activo = true;
$$;

commit;
