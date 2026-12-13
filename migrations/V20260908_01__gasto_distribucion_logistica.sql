-- Distribucion monetaria de partidas de gasto entre ordenes de transporte.
-- Entidad de transporte confirmada: public.log_planifica.
-- PostgreSQL 13+. Ejecutar una sola vez por base de cliente.
begin;
set local lock_timeout = '10s';

create table public.con_gasto_detalle_log_planifica (
    id bigserial primary key,
    id_con_gasto_detalle bigint not null
        references public.con_gasto_detalle(id),
    id_log_planifica bigint not null
        references public.log_planifica(id),
    importe numeric(18, 6) not null,
    observaciones text,
    fecha_registro timestamp with time zone not null default current_timestamp,
    constraint uq_gasto_detalle_log_planifica
        unique (id_con_gasto_detalle, id_log_planifica),
    constraint ck_gasto_log_planifica_importe
        check (importe > 0 and importe <> 'NaN'::numeric)
);

-- El UNIQUE ya indexa la consulta por partida; este indice cubre la consulta por OT.
create index ix_gasto_detalle_log_planifica_ot
    on public.con_gasto_detalle_log_planifica(id_log_planifica);

comment on table public.con_gasto_detalle_log_planifica is
    'Importes de una partida de gasto distribuidos entre registros de log_planifica (OT).';
comment on column public.con_gasto_detalle_log_planifica.importe is
    'Importe asignado en la moneda de con_gasto_detalle. La suma por partida no puede exceder con_gasto_detalle.importe. No representa cantidades fisicas.';
comment on column public.con_gasto_detalle_log_planifica.fecha_registro is
    'Fecha de creacion de la asignacion; no se modifica al cambiar su importe.';

create function public.gasto_distribucion_logistica_validar()
returns trigger
language plpgsql
volatile
security invoker
set search_path = pg_catalog, public, pg_temp
as $function$
declare
    v_anterior bigint;
    v_nuevo bigint;
    v_excluir bigint;
    v_partida bigint;
    v_importe numeric;
    v_distribuido numeric;
begin
    if tg_op <> 'INSERT' then
        v_anterior := old.id_con_gasto_detalle;
    end if;
    if tg_op <> 'DELETE' then
        v_nuevo := new.id_con_gasto_detalle;
        if new.importe is null or new.importe <= 0
           or new.importe::text in ('NaN', 'Infinity', '-Infinity') then
            raise exception using errcode = '23514',
                message = 'El importe distribuido debe ser positivo y finito.';
        end if;
    end if;
    if tg_op = 'UPDATE' then
        v_excluir := old.id;
    end if;

    -- Serializar por partida, no por OT. Al reasignar, tomar ambas en orden.
    -- El UPDATE sin cambio monetario genera una version de fila: a diferencia
    -- de un simple FOR UPDATE, tambien evita lecturas antiguas en REPEATABLE READ.
    -- Los triggers existentes de UPDATE en con_gasto_detalle se ejecutaran.
    for v_partida in
        select distinct origen.id
        from (values (v_anterior), (v_nuevo)) as origen(id)
        where origen.id is not null
        order by origen.id
    loop
        update public.con_gasto_detalle
        set importe = importe
        where id = v_partida;
        if not found then
            raise exception using errcode = '23503',
                message = format('No existe la partida de gasto %s.', v_partida);
        end if;
    end loop;

    if tg_op = 'DELETE' then
        return old;
    end if;

    select g.importe into v_importe
    from public.con_gasto_detalle g
    where g.id = new.id_con_gasto_detalle;

    if v_importe::text in ('NaN', 'Infinity', '-Infinity') then
        raise exception using errcode = '23514',
            message = 'La partida de gasto debe tener un importe finito para distribuirse.';
    end if;

    -- Funcion VOLATILE: consulta posterior al UPDATE que obtuvo el bloqueo.
    -- En UPDATE se excluye la asignacion anterior, incluso si cambia de partida.
    select coalesce(sum(d.importe), 0) into v_distribuido
    from public.con_gasto_detalle_log_planifica d
    where d.id_con_gasto_detalle = new.id_con_gasto_detalle
      and (v_excluir is null or d.id <> v_excluir);

    if v_distribuido + new.importe > v_importe then
        raise exception using errcode = '23514',
            message = format(
                'La distribucion excede el importe de la partida %s. Importe: %s; distribuido en otras OT: %s; solicitado: %s.',
                new.id_con_gasto_detalle, v_importe, v_distribuido, new.importe);
    end if;
    return new;
end;
$function$;

create trigger trg_gasto_distribucion_logistica_validar
before insert or update or delete
on public.con_gasto_detalle_log_planifica
for each row execute function public.gasto_distribucion_logistica_validar();

create function public.gasto_importe_distribucion_logistica_validar()
returns trigger
language plpgsql
volatile
security invoker
set search_path = pg_catalog, public, pg_temp
as $function$
declare
    v_distribuido numeric;
begin
    select sum(d.importe) into v_distribuido
    from public.con_gasto_detalle_log_planifica d
    where d.id_con_gasto_detalle = new.id;

    -- No alterar las reglas legacy de partidas que no tienen distribuciones.
    if v_distribuido is not null then
        if new.importe::text in ('NaN', 'Infinity', '-Infinity')
           or new.importe < v_distribuido then
            raise exception using errcode = '23514',
                message = format(
                    'No se puede establecer el importe de la partida %s en %s: tiene %s distribuido entre OT.',
                    new.id, new.importe, v_distribuido);
        end if;
    end if;
    return new;
end;
$function$;

-- AFTER UPDATE (sin lista de columnas) valida el resultado final incluso si
-- otro BEFORE trigger modifica importe al actualizar una columna diferente.
create trigger trg_gasto_importe_distribucion_logistica_validar
after update on public.con_gasto_detalle
for each row execute function public.gasto_importe_distribucion_logistica_validar();

commit;
