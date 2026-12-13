-- SOLO en base de pruebas, despues de aplicar la migracion.
-- psql -X -v ON_ERROR_STOP=1 -v gasto_id=... -v otro_gasto_id=... -v ot_a=... -v ot_b=... -f este_archivo.sql
-- Usar dos partidas existentes sin distribucion y dos OT distintas existentes.
-- gasto_id/otro_gasto_id son con_gasto_detalle.id, NO el ID del encabezado.
-- ot_a/ot_b son log_planifica.id, NO necesariamente su folio.
-- Consultar primero gasto_distribucion_logistica_diagnostico.sql.
-- Todo cambio de datos se revierte; las secuencias pueden avanzar.
\set ON_ERROR_STOP on
begin;

create temporary table prueba_gasto_ot (
    gasto bigint, otro_gasto bigint, ot_a bigint, ot_b bigint
) on commit drop;
insert into prueba_gasto_ot values
    (:'gasto_id'::bigint, :'otro_gasto_id'::bigint, :'ot_a'::bigint, :'ot_b'::bigint);

create function pg_temp.esperar_error(p_sql text, p_estado text)
returns void language plpgsql as $test$
declare
    v_estado text;
begin
    begin
        execute p_sql;
    exception when others then
        get stacked diagnostics v_estado = returned_sqlstate;
        if v_estado = p_estado then
            return;
        end if;
        raise exception 'Se esperaba SQLSTATE %, se recibio %: %', p_estado, v_estado, sqlerrm;
    end;
    raise exception 'La operacion debio fallar con SQLSTATE %: %', p_estado, p_sql;
end;
$test$;

do $test$
declare
    f record;
    v_asignacion bigint;
    v_total numeric;
    v_faltantes text;
begin
    select * into strict f from prueba_gasto_ot;
    if f.gasto = f.otro_gasto or f.ot_a = f.ot_b then
        raise exception 'Seleccionar dos partidas y dos OT distintas.';
    end if;
    select string_agg(format('%s=%s (%s.id)', parametro, coalesce(id::text, 'NULL'), tabla), '; ')
    into v_faltantes
    from (values
        ('gasto_id', 'public.con_gasto_detalle', f.gasto,
            exists (select 1 from public.con_gasto_detalle where id = f.gasto)),
        ('otro_gasto_id', 'public.con_gasto_detalle', f.otro_gasto,
            exists (select 1 from public.con_gasto_detalle where id = f.otro_gasto)),
        ('ot_a', 'public.log_planifica', f.ot_a,
            exists (select 1 from public.log_planifica where id = f.ot_a)),
        ('ot_b', 'public.log_planifica', f.ot_b,
            exists (select 1 from public.log_planifica where id = f.ot_b))
    ) as comprobacion(parametro, tabla, id, existe)
    where not existe;

    if v_faltantes is not null then
        raise exception using
            errcode = 'P0001',
            message = 'Faltan registros requeridos para preparar la prueba.',
            detail = format('Base: %s. No encontrados o no visibles para el usuario actual: %s.',
                            current_database(), v_faltantes),
            hint = 'Usar IDs de partidas de con_gasto_detalle y IDs de log_planifica. No usar IDs de encabezados ni folios. Si la transaccion quedo abortada, ejecutar ROLLBACK antes de reintentar.';
    end if;
    if exists (select 1 from public.con_gasto_detalle_log_planifica
               where id_con_gasto_detalle in (f.gasto, f.otro_gasto)) then
        raise exception 'Las partidas de prueba deben estar sin distribuciones.';
    end if;

    update public.con_gasto_detalle set importe = 1000 where id = f.gasto;
    update public.con_gasto_detalle set importe = 500 where id = f.otro_gasto;

    -- Asignacion parcial y unicidad del par partida/OT.
    insert into public.con_gasto_detalle_log_planifica(id_con_gasto_detalle, id_log_planifica, importe)
    values (f.gasto, f.ot_a, 600) returning id into v_asignacion;
    perform pg_temp.esperar_error(format(
        'insert into public.con_gasto_detalle_log_planifica(id_con_gasto_detalle,id_log_planifica,importe) values (%L,%L,100)',
        f.gasto, f.ot_a), '23505');

    -- Igualar el limite se permite; excederlo por la minima fraccion se rechaza.
    insert into public.con_gasto_detalle_log_planifica(id_con_gasto_detalle, id_log_planifica, importe)
    values (f.gasto, f.ot_b, 400);
    perform pg_temp.esperar_error(format(
        'update public.con_gasto_detalle_log_planifica set importe=600.000001 where id=%L', v_asignacion), '23514');
    perform pg_temp.esperar_error(format(
        'update public.con_gasto_detalle set importe=999.999999 where id=%L', f.gasto), '23514');

    -- No aceptar importes invalidos ni NaN que evade comparaciones ordinarias.
    perform pg_temp.esperar_error(format(
        'update public.con_gasto_detalle_log_planifica set importe=0 where id=%L', v_asignacion), '23514');
    perform pg_temp.esperar_error(format(
        'update public.con_gasto_detalle_log_planifica set importe=-1 where id=%L', v_asignacion), '23514');
    perform pg_temp.esperar_error(format(
        'update public.con_gasto_detalle_log_planifica set importe=''NaN''::numeric where id=%L', v_asignacion), '23514');
    perform pg_temp.esperar_error(format(
        'update public.con_gasto_detalle set importe=''NaN''::numeric where id=%L', f.gasto), '23514');

    -- Editar sin contar dos veces la misma fila y moverla a otra partida.
    update public.con_gasto_detalle_log_planifica set importe = 500 where id = v_asignacion;
    update public.con_gasto_detalle_log_planifica set id_con_gasto_detalle = f.otro_gasto where id = v_asignacion;
    perform pg_temp.esperar_error(format(
        'update public.con_gasto_detalle_log_planifica set importe=501 where id=%L', v_asignacion), '23514');
    update public.con_gasto_detalle_log_planifica set id_con_gasto_detalle = f.gasto where id = v_asignacion;

    -- Reducir el gasto hasta lo distribuido, y borrar para liberar disponible.
    update public.con_gasto_detalle set importe = 900 where id = f.gasto;
    delete from public.con_gasto_detalle_log_planifica where id = v_asignacion;
    update public.con_gasto_detalle set importe = 400 where id = f.gasto;
    delete from public.con_gasto_detalle_log_planifica where id_con_gasto_detalle = f.gasto;

    -- INSERT de multiples filas debe validar el total de la misma sentencia.
    update public.con_gasto_detalle set importe = 1000 where id = f.gasto;
    perform pg_temp.esperar_error(format(
        'insert into public.con_gasto_detalle_log_planifica(id_con_gasto_detalle,id_log_planifica,importe) values (%L,%L,600),(%L,%L,401)',
        f.gasto, f.ot_a, f.gasto, f.ot_b), '23514');
    select coalesce(sum(importe), 0) into v_total
    from public.con_gasto_detalle_log_planifica where id_con_gasto_detalle = f.gasto;
    if v_total <> 0 then
        raise exception 'El INSERT fallido dejo una distribucion parcial.';
    end if;

    insert into public.con_gasto_detalle_log_planifica(id_con_gasto_detalle,id_log_planifica,importe)
    values (f.gasto,f.ot_a,600), (f.gasto,f.ot_b,400);
    select sum(importe) into v_total from public.con_gasto_detalle_log_planifica
    where id_con_gasto_detalle = f.gasto;
    if v_total <> 1000 then
        raise exception 'Total incorrecto: %', v_total;
    end if;
    raise notice 'Pruebas de distribucion completadas. Se revertiran los datos.';
end;
$test$;

rollback;
