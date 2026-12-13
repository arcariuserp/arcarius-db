/*
    Tabla de relacion entre el catalogo de equipos y los productos (materiales, refacciones, insumos) que son necesarios para dar mantenimiento y reparacion al equipo
    Esto será util para poder identificar cuanto material o refacciones se requieren por equipos que se tiene planeado reparar o dar mantenimiento
*/

create table if not exists tal_equipo_producto (
    id bigserial primary key,
    id_tal_equipo bigint not null,
    id_inv_producto bigint not null,
    cantidad numeric(18, 6) not null,
    periodo_cambio_dias integer,
    vida_util_dias integer,
    constraint fk_tal_equipo_producto_equipo
        foreign key (id_tal_equipo) references tal_equipo(id) on delete cascade,
    constraint fk_tal_equipo_producto_producto
        foreign key (id_inv_producto) references inv_producto(id),
    constraint uq_tal_equipo_producto
        unique (id_tal_equipo, id_inv_producto),
    constraint ck_tal_equipo_producto_cantidad
        check (cantidad > 0),
    constraint ck_tal_equipo_producto_periodo
        check (periodo_cambio_dias is null or periodo_cambio_dias > 0),
    constraint ck_tal_equipo_producto_vida_util
        check (vida_util_dias is null or vida_util_dias > 0)
);

alter table tal_equipo_producto
    add column if not exists periodo_cambio_dias integer,
    add column if not exists vida_util_dias integer;

update tal_equipo_producto
set cantidad = 1
where cantidad is null or cantidad <= 0;

alter table tal_equipo_producto
    alter column cantidad type numeric(18, 6),
    alter column cantidad set not null;

do $$
begin
    if not exists (
        select 1
        from pg_constraint
        where conrelid = 'tal_equipo_producto'::regclass
          and conname = 'uq_tal_equipo_producto'
    ) then
        alter table tal_equipo_producto
            add constraint uq_tal_equipo_producto
            unique (id_tal_equipo, id_inv_producto);
    end if;

    if not exists (
        select 1
        from pg_constraint
        where conrelid = 'tal_equipo_producto'::regclass
          and conname = 'ck_tal_equipo_producto_cantidad'
    ) then
        alter table tal_equipo_producto
            add constraint ck_tal_equipo_producto_cantidad
            check (cantidad > 0);
    end if;

    if not exists (
        select 1
        from pg_constraint
        where conrelid = 'tal_equipo_producto'::regclass
          and conname = 'ck_tal_equipo_producto_periodo'
    ) then
        alter table tal_equipo_producto
            add constraint ck_tal_equipo_producto_periodo
            check (periodo_cambio_dias is null or periodo_cambio_dias > 0);
    end if;

    if not exists (
        select 1
        from pg_constraint
        where conrelid = 'tal_equipo_producto'::regclass
          and conname = 'ck_tal_equipo_producto_vida_util'
    ) then
        alter table tal_equipo_producto
            add constraint ck_tal_equipo_producto_vida_util
            check (vida_util_dias is null or vida_util_dias > 0);
    end if;
end;
$$;

create index if not exists ix_tal_equipo_producto_equipo
    on tal_equipo_producto(id_tal_equipo);

create index if not exists ix_tal_equipo_producto_producto
    on tal_equipo_producto(id_inv_producto);

comment on column tal_equipo_producto.periodo_cambio_dias is
    'Dias recomendados entre cambios preventivos de la refaccion.';

comment on column tal_equipo_producto.vida_util_dias is
    'Vida util tecnica esperada de la refaccion, expresada en dias.';
