-- Disenador visual para los tableros dinamicos de Arcarius.
-- Ejecutar despues de las tablas y funciones actuales de SI Tablero.

create schema if not exists tablero;

create table if not exists rpt_tablero_diseno
(
    id bigserial primary key,
    id_rpt_tablero bigint not null references rpt_tablero(id) on delete cascade,
    numero_version integer not null,
    estado varchar(20) not null default 'borrador',
    configuracion jsonb not null default '{}'::jsonb,
    id_rh_empleado_registro bigint not null,
    id_rh_empleado_publicacion bigint,
    fecha_registro timestamp without time zone not null default now(),
    fecha_actualizacion timestamp without time zone not null default now(),
    fecha_publicacion timestamp without time zone,
    constraint uq_rpt_tablero_diseno_version unique (id_rpt_tablero, numero_version),
    constraint ck_rpt_tablero_diseno_estado check (estado in ('borrador', 'publicado', 'archivado'))
);

create unique index if not exists uq_rpt_tablero_diseno_borrador
    on rpt_tablero_diseno(id_rpt_tablero)
    where estado = 'borrador';

create unique index if not exists uq_rpt_tablero_diseno_publicado
    on rpt_tablero_diseno(id_rpt_tablero)
    where estado = 'publicado';

create table if not exists rpt_tablero_diseno_elemento
(
    id bigserial primary key,
    id_rpt_tablero_diseno bigint not null references rpt_tablero_diseno(id) on delete cascade,
    clave varchar(100) not null,
    tipo varchar(20) not null,
    id_widget bigint,
    id_rpt_widget bigint references rpt_widget(id) on delete cascade,
    contenido_html text,
    layout jsonb not null default '{}'::jsonb,
    configuracion jsonb not null default '{}'::jsonb,
    orden integer not null default 0,
    activo boolean not null default true,
    fecha_registro timestamp without time zone not null default now(),
    constraint uq_rpt_tablero_diseno_elemento unique (id_rpt_tablero_diseno, clave),
    constraint ck_rpt_tablero_diseno_elemento_tipo check (tipo in ('widget', 'text')),
    constraint ck_rpt_tablero_diseno_elemento_contenido check
    (
        (tipo = 'widget' and id_widget is not null and contenido_html is null)
        or (tipo = 'text' and id_widget is null and id_rpt_widget is null)
    )
);

-- Compatibilidad con instalaciones donde la tabla fue creada antes de
-- separar el ID expuesto por el visor del ID real del catalogo rpt_widget.
alter table rpt_tablero_diseno_elemento
    add column if not exists id_widget bigint;

update rpt_tablero_diseno_elemento
set id_widget = id_rpt_widget
where tipo = 'widget'
  and id_widget is null;

alter table rpt_tablero_diseno_elemento
    drop constraint if exists ck_rpt_tablero_diseno_elemento_contenido;

alter table rpt_tablero_diseno_elemento
    add constraint ck_rpt_tablero_diseno_elemento_contenido check
    (
        (tipo = 'widget' and id_widget is not null and contenido_html is null)
        or (tipo = 'text' and id_widget is null and id_rpt_widget is null)
    );

create index if not exists ix_rpt_tablero_diseno_elemento_diseno
    on rpt_tablero_diseno_elemento(id_rpt_tablero_diseno, orden);

create or replace function tablero.dashboard_designer_validar_permiso(
    _id_rh_empleado integer,
    _id_rpt_tablero bigint
)
returns void
language plpgsql
stable
as $$
begin
    if not exists (
        select 1
        from rpt_tablero tablero
        inner join rpt_tablero_empleado permiso
            on permiso.id_rpt_tablero = tablero.id
        where tablero.id = _id_rpt_tablero
          and permiso.id_rh_empleado = _id_rh_empleado
          and tablero.widget = true
    ) then
        raise exception 'El usuario no tiene permiso para disenar este tablero';
    end if;
end;
$$;

create or replace function tablero.dashboard_designer_elementos_iniciales(
    _definicion jsonb
)
returns jsonb
language sql
immutable
as $$
    select coalesce(
        jsonb_agg(
            jsonb_build_object(
                'key', 'widget-' || (elemento.widget->>'id'),
                'type', 'widget',
                'widgetId', (elemento.widget->>'id')::bigint,
                'contentHtml', null,
                'layout',
                    jsonb_build_object(
                        'x', (((elemento.posicion - 1) * 4) % 12)::integer,
                        'y', (((elemento.posicion - 1) / 3) * 6)::integer,
                        'cols', case when elemento.widget->>'type' = 'card' then 3 else 4 end,
                        'rows', case when elemento.widget->>'type' = 'card' then 2 else 6 end
                    ) || coalesce(elemento.widget->'layout', '{}'::jsonb),
                'configuration', '{}'::jsonb,
                'order', elemento.posicion::integer,
                'active', true
            )
            order by elemento.posicion
        ),
        '[]'::jsonb
    )
    from jsonb_array_elements(coalesce(_definicion->'widgets', '[]'::jsonb))
        with ordinality as elemento(widget, posicion);
$$;

create or replace function tablero.dashboard_designer_elementos(
    _id_rpt_tablero_diseno bigint,
    _definicion jsonb
)
returns jsonb
language plpgsql
stable
as $$
declare
    _elementos jsonb;
begin
    if _id_rpt_tablero_diseno is null then
        return tablero.dashboard_designer_elementos_iniciales(_definicion);
    end if;

    select coalesce(
        jsonb_agg(
            jsonb_build_object(
                'id', elemento.id,
                'key', elemento.clave,
                'type', elemento.tipo,
                'widgetId', elemento.id_widget,
                'contentHtml', elemento.contenido_html,
                'layout', elemento.layout,
                'configuration', elemento.configuracion,
                'order', elemento.orden,
                'active', elemento.activo
            )
            order by
                coalesce((elemento.layout->>'y')::integer, 0),
                coalesce((elemento.layout->>'x')::integer, 0),
                elemento.orden,
                elemento.id
        ),
        '[]'::jsonb
    )
    into _elementos
    from rpt_tablero_diseno_elemento elemento
    where elemento.id_rpt_tablero_diseno = _id_rpt_tablero_diseno
      and elemento.activo = true;

    return _elementos;
end;
$$;

create or replace function tablero.dashboard_designer_cargar(
    _id_rh_empleado integer,
    _id_rpt_tablero bigint
)
returns jsonb
language plpgsql
as $$
declare
    _definicion jsonb;
    _id_borrador bigint;
    _version_borrador integer;
    _id_publicado bigint;
    _version_publicada integer;
    _id_diseno bigint;
begin
    perform tablero.dashboard_designer_validar_permiso(_id_rh_empleado, _id_rpt_tablero);
    _definicion := tablero.dashboard_viewer_definicion(_id_rh_empleado, _id_rpt_tablero);

    select diseno.id, diseno.numero_version
    into _id_borrador, _version_borrador
    from rpt_tablero_diseno diseno
    where diseno.id_rpt_tablero = _id_rpt_tablero
      and diseno.estado = 'borrador'
    order by diseno.numero_version desc
    limit 1;

    select diseno.id, diseno.numero_version
    into _id_publicado, _version_publicada
    from rpt_tablero_diseno diseno
    where diseno.id_rpt_tablero = _id_rpt_tablero
      and diseno.estado = 'publicado'
    order by diseno.numero_version desc
    limit 1;

    _id_diseno := coalesce(_id_borrador, _id_publicado);

    return jsonb_build_object(
        'dashboard', jsonb_build_object(
            'id', _id_rpt_tablero,
            'title', coalesce(_definicion->>'title', 'Tablero'),
            'description', _definicion->>'description'
        ),
        'widgets', coalesce(_definicion->'widgets', '[]'::jsonb),
        'elements', tablero.dashboard_designer_elementos(_id_diseno, _definicion),
        'draftVersion', _version_borrador,
        'publishedVersion', _version_publicada,
        'hasDraft', _id_borrador is not null
    );
end;
$$;

create or replace function tablero.dashboard_designer_guardar(
    _id_rh_empleado integer,
    _id_rpt_tablero bigint,
    _payload jsonb
)
returns jsonb
language plpgsql
as $$
declare
    _id_diseno bigint;
    _numero_version integer;
    _elemento jsonb;
    _posicion integer := 0;
    _tipo varchar(20);
    _clave varchar(100);
    _id_widget bigint;
    _id_widget_asignado bigint;
    _id_rpt_widget bigint;
    _x integer;
    _y integer;
    _columnas integer;
    _filas integer;
begin
    perform tablero.dashboard_designer_validar_permiso(_id_rh_empleado, _id_rpt_tablero);

    if jsonb_typeof(coalesce(_payload->'elements', '[]'::jsonb)) <> 'array' then
        raise exception 'Los elementos del diseno deben enviarse como arreglo JSON';
    end if;
    if jsonb_array_length(coalesce(_payload->'elements', '[]'::jsonb)) > 200 then
        raise exception 'El tablero no puede contener mas de 200 elementos';
    end if;

    select diseno.id, diseno.numero_version
    into _id_diseno, _numero_version
    from rpt_tablero_diseno diseno
    where diseno.id_rpt_tablero = _id_rpt_tablero
      and diseno.estado = 'borrador'
    order by diseno.numero_version desc
    limit 1
    for update;

    if _id_diseno is null then
        select coalesce(max(diseno.numero_version), 0) + 1
        into _numero_version
        from rpt_tablero_diseno diseno
        where diseno.id_rpt_tablero = _id_rpt_tablero;

        insert into rpt_tablero_diseno(
            id_rpt_tablero, numero_version, estado, configuracion,
            id_rh_empleado_registro, fecha_registro, fecha_actualizacion
        ) values (
            _id_rpt_tablero, _numero_version, 'borrador',
            coalesce(_payload->'configuration', '{}'::jsonb),
            _id_rh_empleado, now(), now()
        ) returning id into _id_diseno;
    else
        update rpt_tablero_diseno
        set configuracion = coalesce(_payload->'configuration', '{}'::jsonb),
            fecha_actualizacion = now()
        where id = _id_diseno;
    end if;

    delete from rpt_tablero_diseno_elemento
    where id_rpt_tablero_diseno = _id_diseno;

    for _elemento in
        select value
        from jsonb_array_elements(coalesce(_payload->'elements', '[]'::jsonb))
    loop
        _posicion := _posicion + 1;
        _tipo := lower(coalesce(nullif(_elemento->>'type', ''), 'widget'));
        _clave := left(coalesce(nullif(_elemento->>'key', ''), _tipo || '-' || _posicion), 100);
        _id_widget := case
            when _tipo = 'widget' then nullif(_elemento->>'widgetId', '')::bigint
            else null
        end;
        _id_widget_asignado := null;
        _id_rpt_widget := null;
        _x := coalesce((_elemento#>>'{layout,x}')::integer, 0);
        _y := coalesce((_elemento#>>'{layout,y}')::integer, 0);
        _columnas := coalesce((_elemento#>>'{layout,cols}')::integer, 4);
        _filas := coalesce((_elemento#>>'{layout,rows}')::integer, 4);

        if _tipo not in ('widget', 'text') then
            raise exception 'Tipo de elemento no permitido: %', _tipo;
        end if;
        if _x < 0 or _x > 11 or _y < 0 or _columnas < 1 or _columnas > 12
           or _filas < 1 or _filas > 40 or (_x + _columnas) > 12 then
            raise exception 'La posicion o el tamano del elemento % no es valido', _clave;
        end if;
        if _tipo = 'widget' and _id_widget is null then
            raise exception 'El elemento % no contiene widgetId', _clave;
        end if;
        if _tipo = 'widget' then
            select asignacion.id_rpt_widget
            into _id_widget_asignado
            from rpt_tablero_widget asignacion
            where asignacion.id_rpt_tablero = _id_rpt_tablero
              and coalesce(asignacion.activo, true) = true
              and (
                    asignacion.id = _id_widget
                    or asignacion.id_rpt_widget = _id_widget
              )
            order by case when asignacion.id = _id_widget then 0 else 1 end
            limit 1;

            if _id_widget_asignado is null then
                raise exception 'El widget % no pertenece al tablero %', _id_widget, _id_rpt_tablero;
            end if;

            -- Algunas instalaciones historicas usan en rpt_tablero_widget un
            -- identificador de instancia que no corresponde a rpt_widget.id.
            -- Conservamos la referencia de catalogo solamente cuando existe;
            -- id_widget sigue siendo el contrato obligatorio del visor.
            select widget.id
            into _id_rpt_widget
            from rpt_widget widget
            where widget.id = _id_widget
               or widget.id = _id_widget_asignado
            order by case when widget.id = _id_widget then 0 else 1 end
            limit 1;
        end if;
        if _tipo = 'text' and length(coalesce(_elemento->>'contentHtml', '')) > 100000 then
            raise exception 'El contenido del elemento % excede el limite permitido', _clave;
        end if;

        insert into rpt_tablero_diseno_elemento(
            id_rpt_tablero_diseno, clave, tipo, id_widget, id_rpt_widget,
            contenido_html, layout, configuracion, orden, activo
        ) values (
            _id_diseno,
            _clave,
            _tipo,
            _id_widget,
            _id_rpt_widget,
            case when _tipo = 'text' then coalesce(_elemento->>'contentHtml', '') else null end,
            jsonb_build_object('x', _x, 'y', _y, 'cols', _columnas, 'rows', _filas),
            coalesce(_elemento->'configuration', '{}'::jsonb),
            coalesce((_elemento->>'order')::integer, _posicion),
            coalesce((_elemento->>'active')::boolean, true)
        );
    end loop;

    return tablero.dashboard_designer_cargar(_id_rh_empleado, _id_rpt_tablero);
end;
$$;

create or replace function tablero.dashboard_designer_publicar(
    _id_rh_empleado integer,
    _id_rpt_tablero bigint
)
returns jsonb
language plpgsql
as $$
declare
    _id_diseno bigint;
begin
    perform tablero.dashboard_designer_validar_permiso(_id_rh_empleado, _id_rpt_tablero);

    select diseno.id
    into _id_diseno
    from rpt_tablero_diseno diseno
    where diseno.id_rpt_tablero = _id_rpt_tablero
      and diseno.estado = 'borrador'
    order by diseno.numero_version desc
    limit 1
    for update;

    if _id_diseno is null then
        raise exception 'No existe un diseno borrador para publicar';
    end if;

    update rpt_tablero_diseno
    set estado = 'archivado'
    where id_rpt_tablero = _id_rpt_tablero
      and estado = 'publicado';

    update rpt_tablero_diseno
    set estado = 'publicado',
        id_rh_empleado_publicacion = _id_rh_empleado,
        fecha_publicacion = now(),
        fecha_actualizacion = now()
    where id = _id_diseno;

    return tablero.dashboard_designer_cargar(_id_rh_empleado, _id_rpt_tablero);
end;
$$;

create or replace function tablero.dashboard_viewer_diseno(
    _id_rh_empleado integer,
    _id_rpt_tablero bigint
)
returns jsonb
language plpgsql
stable
as $$
declare
    _definicion jsonb;
    _id_diseno bigint;
    _numero_version integer;
begin
    perform tablero.dashboard_designer_validar_permiso(_id_rh_empleado, _id_rpt_tablero);
    _definicion := tablero.dashboard_viewer_definicion(_id_rh_empleado, _id_rpt_tablero);

    select diseno.id, diseno.numero_version
    into _id_diseno, _numero_version
    from rpt_tablero_diseno diseno
    where diseno.id_rpt_tablero = _id_rpt_tablero
      and diseno.estado = 'publicado'
    order by diseno.numero_version desc
    limit 1;

    return jsonb_build_object(
        'dashboardId', _id_rpt_tablero,
        'version', _numero_version,
        'elements', tablero.dashboard_designer_elementos(_id_diseno, _definicion)
    );
end;
$$;

comment on table rpt_tablero_diseno is
    'Versiones borrador, publicadas y archivadas del lienzo de un tablero dinamico.';

comment on table rpt_tablero_diseno_elemento is
    'Widgets y textos posicionados dentro de una version del lienzo.';
