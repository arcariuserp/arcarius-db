-- Arcarius SI Tablero - Migracion propuesta Widget Editor
-- Fecha: 2026-07-19

-- Arcarius SI Tablero - Widget Editor
-- Propuesta de modelo de datos para crear, versionar, publicar y asignar widgets.
-- No ejecutar sin validar primero contra la estructura real de rpt_tablero,
-- rpt_tablero_detalle y rh_empleado de cada cliente.

create table if not exists rpt_widget
(
    id bigserial primary key,
    codigo varchar(80) not null,
    nombre varchar(150) not null,
    descripcion varchar(500),
    modulo varchar(80),
    etiquetas jsonb not null default '[]'::jsonb,
    activo boolean not null default true,
    id_rh_empleado_creacion bigint not null,
    fecha_registro timestamp without time zone not null default now(),
    fecha_actualizacion timestamp without time zone not null default now(),
    constraint uq_rpt_widget_codigo unique (codigo)
);

create table if not exists rpt_widget_version
(
    id bigserial primary key,
    id_rpt_widget bigint not null references rpt_widget(id),
    numero_version integer not null,
    estado varchar(20) not null default 'borrador',
    consulta_sql text not null,
    visualizacion jsonb not null default '{}'::jsonb,
    configuracion jsonb not null default '{}'::jsonb,
    observaciones varchar(500),
    checksum varchar(128),
    id_rh_empleado_creacion bigint not null,
    id_rh_empleado_publicacion bigint,
    fecha_registro timestamp without time zone not null default now(),
    fecha_publicacion timestamp without time zone,
    constraint uq_rpt_widget_version unique (id_rpt_widget, numero_version),
    constraint ck_rpt_widget_version_estado check (estado in ('borrador', 'publicado', 'archivado'))
);

create table if not exists rpt_widget_parametro
(
    id bigserial primary key,
    id_rpt_widget_version bigint not null references rpt_widget_version(id),
    nombre varchar(80) not null,
    etiqueta varchar(150) not null,
    tipo varchar(30) not null,
    control varchar(30) not null,
    requerido boolean not null default false,
    valor_default jsonb,
    configuracion jsonb not null default '{}'::jsonb,
    orden integer not null default 0,
    activo boolean not null default true,
    constraint uq_rpt_widget_parametro unique (id_rpt_widget_version, nombre),
    constraint ck_rpt_widget_parametro_tipo check (tipo in ('text', 'number', 'integer', 'decimal', 'date', 'date-range', 'boolean', 'select', 'multi-select'))
);

create table if not exists rpt_widget_columna
(
    id bigserial primary key,
    id_rpt_widget_version bigint not null references rpt_widget_version(id),
    nombre varchar(120) not null,
    etiqueta varchar(150),
    tipo_jdbc integer,
    tipo_base_datos varchar(80),
    clase_java varchar(150),
    rol_semantico varchar(30) not null default 'dimension',
    formato varchar(30),
    configuracion jsonb not null default '{}'::jsonb,
    orden integer not null default 0,
    activo boolean not null default true,
    constraint uq_rpt_widget_columna unique (id_rpt_widget_version, nombre),
    constraint ck_rpt_widget_columna_rol check (rol_semantico in ('dimension', 'medida', 'serie', 'fecha', 'valor', 'link', 'texto'))
);

create table if not exists rpt_widget_interaccion
(
    id bigserial primary key,
    id_rpt_widget_version bigint not null references rpt_widget_version(id),
    evento varchar(30) not null default 'pointClick',
    accion varchar(30) not null,
    campo_origen varchar(120),
    destino_tipo varchar(30),
    destino varchar(250),
    configuracion jsonb not null default '{}'::jsonb,
    orden integer not null default 0,
    activo boolean not null default true,
    constraint ck_rpt_widget_interaccion_accion check (accion in ('filter', 'drilldown', 'detail', 'navigate'))
);

create table if not exists rpt_tablero_detalle_widget
(
    id bigserial primary key,
    id_rpt_tablero_detalle bigint not null references rpt_tablero_detalle(id),
    id_rpt_widget bigint not null references rpt_widget(id),
    id_rpt_widget_version bigint references rpt_widget_version(id),
    layout jsonb not null default '{}'::jsonb,
    configuracion jsonb not null default '{}'::jsonb,
    orden integer not null default 0,
    activo boolean not null default true,
    fecha_registro timestamp without time zone not null default now(),
    constraint uq_rpt_tablero_detalle_widget unique (id_rpt_tablero_detalle, id_rpt_widget)
);

create table if not exists rpt_widget_ejecucion
(
    id bigserial primary key,
    id_rpt_widget_version bigint references rpt_widget_version(id),
    id_rh_empleado bigint not null,
    tipo varchar(20) not null,
    parametros jsonb not null default '{}'::jsonb,
    exitoso boolean not null,
    filas integer not null default 0,
    tiempo_ms integer not null default 0,
    mensaje varchar(500),
    fecha_registro timestamp without time zone not null default now(),
    constraint ck_rpt_widget_ejecucion_tipo check (tipo in ('preview', 'visor', 'validacion'))
);

create table if not exists rpt_widget_plantilla
(
    id bigserial primary key,
    codigo varchar(80) not null,
    nombre varchar(150) not null,
    descripcion varchar(500),
    tipo_visualizacion varchar(30) not null,
    configuracion jsonb not null default '{}'::jsonb,
    activo boolean not null default true,
    orden integer not null default 0,
    constraint uq_rpt_widget_plantilla_codigo unique (codigo)
);

create index if not exists ix_rpt_widget_modulo on rpt_widget(modulo);
create index if not exists ix_rpt_widget_version_widget_estado on rpt_widget_version(id_rpt_widget, estado);
create index if not exists ix_rpt_tablero_detalle_widget_detalle on rpt_tablero_detalle_widget(id_rpt_tablero_detalle);
create index if not exists ix_rpt_widget_ejecucion_version_fecha on rpt_widget_ejecucion(id_rpt_widget_version, fecha_registro desc);

-- Arcarius SI Tablero - Widget Editor
-- Funciones PostgreSQL del editor visual de widgets.
-- Requiere ejecutar primero functions/tablero/widget_editor_schema.sql.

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

create or replace function tablero.widget_editor_catalogo(_id_rh_empleado integer, _filtros jsonb default '{}'::jsonb)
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
        where ((_filtros->>'activo') is null or w.activo = (_filtros->>'activo')::boolean)
          and (coalesce(_filtros->>'busqueda', '') = ''
               or lower(w.nombre || ' ' || w.codigo || ' ' || coalesce(w.descripcion, ''))
                  like '%' || lower(_filtros->>'busqueda') || '%')
          and (coalesce(_filtros->>'modulo', '') = '' or w.modulo = _filtros->>'modulo')
    ) src;
$$;

create or replace function tablero.widget_editor_carga(_id_rh_empleado integer, _id_rpt_widget bigint)
returns jsonb
language sql
stable
as $$
    select coalesce((
        select jsonb_build_object(
            'widget', to_jsonb(w),
            'version', to_jsonb(v),
            'parametros', coalesce((
                select jsonb_agg(to_jsonb(p) order by p.orden, p.id)
                from rpt_widget_parametro p
                where p.id_rpt_widget_version = v.id
            ), '[]'::jsonb),
            'columnas', coalesce((
                select jsonb_agg(to_jsonb(c) order by c.orden, c.id)
                from rpt_widget_columna c
                where c.id_rpt_widget_version = v.id
            ), '[]'::jsonb),
            'interacciones', coalesce((
                select jsonb_agg(to_jsonb(i) order by i.orden, i.id)
                from rpt_widget_interaccion i
                where i.id_rpt_widget_version = v.id
            ), '[]'::jsonb)
        )
        from rpt_widget w
        left join lateral (
            select *
            from rpt_widget_version v0
            where v0.id_rpt_widget = w.id
            order by case when v0.estado = 'borrador' then 0 else 1 end, v0.numero_version desc
            limit 1
        ) v on true
        where w.id = _id_rpt_widget
    ), '{}'::jsonb);
$$;

create or replace function tablero.widget_editor_guardar_borrador(_id_rh_empleado integer, _payload jsonb)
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
        insert into rpt_widget(codigo, nombre, descripcion, modulo, etiquetas, activo, id_rh_empleado_creacion)
        values (
            coalesce(nullif(_payload->>'codigo', ''), 'widget_' || replace(extract(epoch from clock_timestamp())::text, '.', '')),
            coalesce(nullif(_payload->>'nombre', ''), 'Widget sin nombre'),
            nullif(_payload->>'descripcion', ''),
            nullif(_payload->>'modulo', ''),
            coalesce(_payload->'etiquetas', '[]'::jsonb),
            coalesce((_payload->>'activo')::boolean, true),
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
            activo = coalesce((_payload->>'activo')::boolean, activo),
            fecha_actualizacion = now()
        where id = _id_widget;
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
            id_rpt_widget, numero_version, estado, consulta_sql, visualizacion,
            configuracion, observaciones, id_rh_empleado_creacion
        )
        values (
            _id_widget,
            _version,
            'borrador',
            coalesce(_payload->>'sql', ''),
            coalesce(_payload->'visualizacion', '{}'::jsonb),
            coalesce(_payload->'configuracion', '{}'::jsonb),
            nullif(_payload->>'observaciones', ''),
            _id_rh_empleado
        )
        returning id into _id_version;
    else
        update rpt_widget_version
        set consulta_sql = coalesce(_payload->>'sql', consulta_sql),
            visualizacion = coalesce(_payload->'visualizacion', visualizacion),
            configuracion = coalesce(_payload->'configuracion', configuracion),
            observaciones = nullif(_payload->>'observaciones', '')
        where id = _id_version;
    end if;

    delete from rpt_widget_parametro where id_rpt_widget_version = _id_version;
    for _item in select * from jsonb_array_elements(coalesce(_payload->'parametros', '[]'::jsonb)) loop
        insert into rpt_widget_parametro(
            id_rpt_widget_version, nombre, etiqueta, tipo, control, requerido,
            valor_default, configuracion, orden, activo
        )
        values (
            _id_version,
            _item->>'nombre',
            coalesce(nullif(_item->>'etiqueta', ''), _item->>'nombre'),
            coalesce(nullif(_item->>'tipo', ''), 'text'),
            coalesce(nullif(_item->>'control', ''), 'text'),
            coalesce((_item->>'requerido')::boolean, false),
            _item->'valorDefault',
            coalesce(_item->'configuracion', '{}'::jsonb),
            coalesce((_item->>'orden')::integer, 0),
            coalesce((_item->>'activo')::boolean, true)
        );
    end loop;

    delete from rpt_widget_columna where id_rpt_widget_version = _id_version;
    for _item in select * from jsonb_array_elements(coalesce(_payload->'columnas', '[]'::jsonb)) loop
        insert into rpt_widget_columna(
            id_rpt_widget_version, nombre, etiqueta, tipo_jdbc, tipo_base_datos,
            clase_java, rol_semantico, formato, configuracion, orden, activo
        )
        values (
            _id_version,
            _item->>'nombre',
            nullif(_item->>'etiqueta', ''),
            nullif(_item->>'tipoJdbc', '')::integer,
            nullif(_item->>'tipoBaseDatos', ''),
            nullif(_item->>'claseJava', ''),
            coalesce(nullif(_item->>'rolSemantico', ''), 'dimension'),
            nullif(_item->>'formato', ''),
            coalesce(_item->'configuracion', '{}'::jsonb),
            coalesce((_item->>'orden')::integer, 0),
            coalesce((_item->>'activo')::boolean, true)
        );
    end loop;

    delete from rpt_widget_interaccion where id_rpt_widget_version = _id_version;
    for _item in select * from jsonb_array_elements(coalesce(_payload->'interacciones', '[]'::jsonb)) loop
        insert into rpt_widget_interaccion(
            id_rpt_widget_version, evento, accion, campo_origen, destino_tipo,
            destino, configuracion, orden, activo
        )
        values (
            _id_version,
            coalesce(nullif(_item->>'evento', ''), 'pointClick'),
            coalesce(nullif(_item->>'accion', ''), 'filter'),
            nullif(_item->>'campoOrigen', ''),
            nullif(_item->>'destinoTipo', ''),
            nullif(_item->>'destino', ''),
            coalesce(_item->'configuracion', '{}'::jsonb),
            coalesce((_item->>'orden')::integer, 0),
            coalesce((_item->>'activo')::boolean, true)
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
    _version rpt_widget_version;
begin
    select *
    into _version
    from rpt_widget_version
    where id = _id_rpt_widget_version
      and id_rpt_widget = _id_rpt_widget;

    if not found then
        raise exception 'No se encontro la version del widget';
    end if;

    if _version.estado <> 'borrador' then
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

    return tablero.widget_editor_carga(_id_rh_empleado, _id_rpt_widget);
end;
$$;

create or replace function tablero.widget_editor_asignar(_id_rh_empleado integer, _payload jsonb)
returns jsonb
language plpgsql
as $$
declare
    _id bigint;
begin
    if nullif(_payload->>'idRptTableroDetalle', '') is null then
        raise exception 'Debe indicar idRptTableroDetalle existente';
    end if;

    insert into rpt_tablero_detalle_widget(
        id_rpt_tablero_detalle, id_rpt_widget, id_rpt_widget_version,
        layout, configuracion, orden, activo
    )
    values (
        (_payload->>'idRptTableroDetalle')::bigint,
        (_payload->>'idWidget')::bigint,
        nullif(_payload->>'idWidgetVersion', '')::bigint,
        coalesce(_payload->'layout', '{}'::jsonb),
        coalesce(_payload->'configuracion', '{}'::jsonb),
        coalesce((_payload->>'orden')::integer, 0),
        coalesce((_payload->>'activo')::boolean, true)
    )
    on conflict (id_rpt_tablero_detalle, id_rpt_widget)
    do update set
        id_rpt_widget_version = excluded.id_rpt_widget_version,
        layout = excluded.layout,
        configuracion = excluded.configuracion,
        orden = excluded.orden,
        activo = excluded.activo
    returning id into _id;

    return (
        select to_jsonb(t)
        from rpt_tablero_detalle_widget t
        where t.id = _id
    );
end;
$$;

create or replace function tablero.widget_editor_versiones(_id_rh_empleado integer, _id_rpt_widget bigint)
returns jsonb
language sql
stable
as $$
    select coalesce(jsonb_agg(to_jsonb(v) order by v.numero_version desc), '[]'::jsonb)
    from rpt_widget_version v
    where v.id_rpt_widget = _id_rpt_widget;
$$;

create or replace function tablero.widget_editor_plantillas(_id_rh_empleado integer)
returns jsonb
language sql
stable
as $$
    select coalesce(jsonb_agg(to_jsonb(p) order by p.orden, p.nombre), '[]'::jsonb)
    from rpt_widget_plantilla p
    where p.activo = true;
$$;
