-- Restringe el explorador de datasets a vistas administradas dentro del schema tablero.
-- Compatible con PostgreSQL 13 o superior.

create schema if not exists tablero;

comment on schema tablero is
    'Vistas y vistas materializadas autorizadas para tableros y exploradores analiticos.';

revoke create on schema tablero from public;

-- Compatibilidad si se alcanzo a ejecutar una revision preliminar con el nombre plural.
alter table rpt_dataset
    drop constraint if exists ck_rpt_dataset_vista_tableros;

do $$
begin
    if not exists (
        select 1
        from pg_constraint
        where conname = 'ck_rpt_dataset_vista_tablero'
          and conrelid = 'rpt_dataset'::regclass
    ) then
        alter table rpt_dataset
            add constraint ck_rpt_dataset_vista_tablero
            check (vista ~ '^tablero[.]vw_ds_[a-z0-9_]+$') not valid;
    end if;
end;
$$;

create or replace function validar_rpt_dataset_vista()
returns trigger
language plpgsql
as $$
declare
    _esquema text;
    _nombre text;
    _tipo "char";
begin
    select namespace.nspname, relacion.relname, relacion.relkind
    into _esquema, _nombre, _tipo
    from pg_class relacion
    inner join pg_namespace namespace on namespace.oid = relacion.relnamespace
    where relacion.oid = to_regclass(new.vista);

    if not found then
        raise exception 'La vista configurada para el dataset no existe: %', new.vista;
    end if;

    if _esquema <> 'tablero' then
        raise exception 'Los datasets solo pueden utilizar vistas del schema tablero';
    end if;

    if _tipo not in ('v', 'm') then
        raise exception 'El objeto configurado debe ser una vista o vista materializada';
    end if;

    if _nombre !~ '^vw_ds_[a-z0-9_]+$' then
        raise exception 'La vista debe utilizar el nombre tablero.vw_ds_*';
    end if;

    new.vista := _esquema || '.' || _nombre;
    return new;
end;
$$;

drop trigger if exists trg_rpt_dataset_validar_vista on rpt_dataset;

create trigger trg_rpt_dataset_validar_vista
before insert or update of vista on rpt_dataset
for each row
execute function validar_rpt_dataset_vista();

do $$
declare
    _dataset record;
    _tipo "char";
begin
    for _dataset in select id, vista from rpt_dataset loop
        if _dataset.vista !~ '^tablero[.]vw_ds_[a-z0-9_]+$' then
            raise exception 'El dataset % contiene una vista fuera de la convencion autorizada: %',
                _dataset.id, _dataset.vista;
        end if;

        select relacion.relkind
        into _tipo
        from pg_class relacion
        inner join pg_namespace namespace on namespace.oid = relacion.relnamespace
        where relacion.oid = to_regclass(_dataset.vista)
          and namespace.nspname = 'tablero';

        if not found or _tipo not in ('v', 'm') then
            raise exception 'El dataset % no apunta a una vista autorizada existente: %',
                _dataset.id, _dataset.vista;
        end if;
    end loop;
end;
$$;

alter table rpt_dataset
    validate constraint ck_rpt_dataset_vista_tablero;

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

comment on function validar_rpt_dataset_vista() is
    'Valida que cada dataset utilice exclusivamente vistas tablero.vw_ds_* existentes.';

comment on trigger trg_rpt_dataset_validar_vista on rpt_dataset is
    'Impide registrar tablas, vistas de otros schemas o nombres fuera de la convencion vw_ds_*.';
