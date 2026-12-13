-- Explorador de datasets para Consultor.
-- Cada dataset apunta a una vista interna previamente validada; Angular nunca envia SQL.

create table if not exists rpt_dataset (
    id bigserial primary key,
    descripcion varchar(180) not null,
    observaciones text,
    vista varchar(180) not null,
    orden smallint not null default 0,
    activo boolean not null default true,
    constraint uq_rpt_dataset_descripcion unique (descripcion)
);

create table if not exists rpt_dataset_campo (
    id bigserial primary key,
    id_rpt_dataset bigint not null references rpt_dataset,
    campo varchar(120) not null,
    descripcion varchar(180) not null,
    tipo_dato varchar(20) not null default 'text',
    visible boolean not null default true,
    filtrable boolean not null default false,
    multiple boolean not null default false,
    orden smallint not null default 0,
    opciones jsonb,
    constraint uq_rpt_dataset_campo unique (id_rpt_dataset, campo),
    constraint ck_rpt_dataset_campo_tipo check (tipo_dato in ('text', 'number', 'date', 'currency'))
);

create table if not exists rpt_dataset_empleado (
    id bigserial primary key,
    id_rh_empleado bigint not null references rh_empleado,
    id_rpt_dataset bigint not null references rpt_dataset,
    constraint uq_rpt_dataset_empleado unique (id_rh_empleado, id_rpt_dataset)
);

create index if not exists idx_rpt_dataset_empleado_usuario_dataset
    on rpt_dataset_empleado (id_rh_empleado, id_rpt_dataset);

create or replace function json_rpt_dataset_listado(_id_rh_empleado bigint)
returns json
language sql
stable
as $$
    select coalesce(json_agg(row_to_json(datos)), '[]'::json)
    from (
        select dataset.id, dataset.descripcion, dataset.observaciones
        from rpt_dataset dataset
        inner join rpt_dataset_empleado permiso
            on permiso.id_rpt_dataset = dataset.id
        where permiso.id_rh_empleado = _id_rh_empleado
          and dataset.activo
        order by dataset.orden, dataset.descripcion
    ) datos;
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
                            campo.opciones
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

create or replace function json_rpt_dataset_ejecutar(
    _id_rh_empleado bigint,
    _id_rpt_dataset bigint,
    _filtros jsonb default '{}'::jsonb,
    _columnas jsonb default '[]'::jsonb,
    _limite integer default 100,
    _desplazamiento integer default 0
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
begin
    select to_regclass(dataset.vista) into _vista
    from rpt_dataset dataset
    inner join rpt_dataset_empleado permiso
        on permiso.id_rpt_dataset = dataset.id
    where dataset.id = _id_rpt_dataset
      and dataset.activo
      and permiso.id_rh_empleado = _id_rh_empleado;

    if _vista is null then
        raise exception 'Dataset no disponible o vista no configurada correctamente';
    end if;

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

    execute format('select count(*) from %s%s', _vista, _where)
        using _filtros
        into _total;

    execute format(
        'select coalesce(jsonb_agg(to_jsonb(datos)), ''[]''::jsonb) '
        || 'from (select %s from %s%s limit $2 offset $3) datos',
        _campos, _vista, _where
    ) using _filtros, least(greatest(_limite, 1), 500), greatest(_desplazamiento, 0)
        into _datos;

    return json_build_object(
        'columnas', _columnas_respuesta,
        'datos', _datos,
        'total', _total,
        'limite', least(greatest(_limite, 1), 500),
        'desplazamiento', greatest(_desplazamiento, 0)
    );
end;
$$;

comment on table rpt_dataset is 'Dataset basado en vista PostgreSQL, autorizado y configurable para el explorador del Consultor.';
comment on table rpt_dataset_campo is 'Campos permitidos de cada dataset; controla visibilidad, filtros y opciones.';
