-- Ejecutar completo en una BASE DE PRUEBAS despues de V20260908_01 y 02.
-- Busca datos existentes compatibles, sin IDs ficticios ni cambios persistidos.
-- Los nextval consumidos NO se revierten con ROLLBACK.
begin;
set local lock_timeout = '5s';
set local statement_timeout = '60s';
do $$
declare
    v_usuario bigint; v_gasto bigint; v_partida bigint; v_ot bigint;
    v_id bigint; v_inicial jsonb; v_actual jsonb; v_importe numeric := 0.000001;
begin
    if contabilidad.gasto_modo_edicion(1) is not true then
        raise exception 'El estatus 1 debe permitir edicion.';
    end if;
    select distinct v.id_rh_empleado, g.id, d.id, ot.id
      into v_usuario, v_gasto, v_partida, v_ot
    from public.con_gasto_encabezado g
    join public.con_gasto_detalle d on d.id_con_gasto_encabezado = g.id
    join public.rh_empleado_doc_estatus_visible v on v.id_doc_estatus = g.id_doc_estatus and v.id_doc_tipo = 1001
    cross join public.log_planifica ot
    where contabilidad.gasto_modo_edicion(g.id_doc_estatus)
      and contabilidad.gasto_modo_edicion(d.id_doc_estatus)
      and d.importe::text not in ('NaN', 'Infinity', '-Infinity')
      and d.importe - coalesce((select sum(a.importe) from public.con_gasto_detalle_log_planifica a where a.id_con_gasto_detalle = d.id), 0) >= 0.000002
      and contabilidad.gasto_ot_compatible(v.id_rh_empleado, g.id, ot.id)
      and not exists (select 1 from public.con_gasto_detalle_log_planifica a where a.id_con_gasto_detalle = d.id and a.id_log_planifica = ot.id)
    limit 1;
    if v_partida is null then
        raise exception 'No hay una partida editable con saldo y una OT sin asignar de la misma empresa, visible para el mismo empleado (tipos 1001 y 1046). Prepare esos datos de prueba y repita.';
    end if;
    raise notice 'Prueba: empleado %, gasto %, partida %, OT %', v_usuario, v_gasto, v_partida, v_ot;
    perform contabilidad.gasto_partida_validar(v_usuario, v_partida, true);
    v_inicial := contabilidad.gasto_ot_resumen(v_usuario, v_partida);
    if (contabilidad.gasto_obtener(v_usuario, v_gasto)->>'ModoEdicion')::boolean is not true
       or jsonb_typeof(contabilidad.gasto_partidas_obtener(v_usuario, v_gasto)) <> 'array' then
        raise exception 'Contrato de encabezado/partidas incorrecto.';
    end if;
    v_actual := contabilidad.gasto_ot_guardar(v_usuario, v_partida, -1, v_ot, v_importe, 'Prueba temporal');
    select id into v_id from public.con_gasto_detalle_log_planifica
    where id_con_gasto_detalle = v_partida and id_log_planifica = v_ot;
    if (v_actual->>'distribuido')::numeric <> (v_inicial->>'distribuido')::numeric + v_importe then
        raise exception 'Saldo incorrecto despues del alta.';
    end if;
    v_actual := contabilidad.gasto_ot_guardar(v_usuario, v_partida, v_id, v_ot, 2 * v_importe, 'Prueba de edicion');
    if (v_actual->>'disponible')::numeric <> (v_inicial->>'disponible')::numeric - 2 * v_importe then
        raise exception 'Saldo incorrecto despues de editar.';
    end if;
    begin
        perform contabilidad.gasto_ot_guardar(v_usuario, v_partida, v_id, v_ot, (v_inicial->>'importe')::numeric + 1, null);
        raise exception 'Se permitio exceder el importe de la partida.';
    exception when check_violation then null;
    end;
    begin
        perform contabilidad.gasto_ot_guardar(v_usuario, v_partida, -1, v_ot, v_importe, null);
        raise exception 'Se permitio duplicar la OT en una partida.';
    exception when unique_violation then null;
    end;
    begin
        perform contabilidad.gasto_ot_guardar(v_usuario, v_partida, v_id, v_ot, 0.0000001, null);
        raise exception 'Se permitieron mas de seis decimales.';
    exception when check_violation then null;
    end;
    begin
        perform contabilidad.gasto_ot_resumen(null, v_partida);
        raise exception 'Se permitio consultar sin un empleado autorizado.';
    exception when insufficient_privilege then null;
    end;
    v_actual := contabilidad.gasto_ot_eliminar(v_usuario, v_partida, v_id);
    if v_actual <> v_inicial then raise exception 'Eliminar no restablecio el resumen inicial.'; end if;
    raise notice 'OK: edicion, contratos, alta, cambio, limite, duplicado, precision, permisos y eliminacion.';
end;
$$;
rollback;
