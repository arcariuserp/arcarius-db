create or replace function sistema.marcar_notificaciones_leidas(p_id_rh_empleado integer)
returns integer
language plpgsql
as $$
declare
    v_total integer := 0;
    v_rows integer;
begin
    update clb_membresia_comentario_notificado set leido = now() where leido is null and id_rh_empleado = p_id_rh_empleado;
    get diagnostics v_rows = row_count; v_total := v_total + v_rows;
    update crm_actividad_comentario_notificado set leido = now() where leido is null and id_rh_empleado = p_id_rh_empleado;
    get diagnostics v_rows = row_count; v_total := v_total + v_rows;
    update crm_incidencia_comentario_notificado set leido = now() where leido is null and id_rh_empleado = p_id_rh_empleado;
    get diagnostics v_rows = row_count; v_total := v_total + v_rows;
    update crm_nota_comentario_notificado set leido = now() where leido is null and id_rh_empleado = p_id_rh_empleado;
    get diagnostics v_rows = row_count; v_total := v_total + v_rows;
    update crm_oportunidad_comentario_notificado set leido = now() where leido is null and id_rh_empleado = p_id_rh_empleado;
    get diagnostics v_rows = row_count; v_total := v_total + v_rows;
    update crm_proyecto_actividad_comentario_notificado set leido = now() where leido is null and id_rh_empleado = p_id_rh_empleado;
    get diagnostics v_rows = row_count; v_total := v_total + v_rows;
    update crm_proyecto_comentario_notificado set leido = now() where leido is null and id_rh_empleado = p_id_rh_empleado;
    get diagnostics v_rows = row_count; v_total := v_total + v_rows;
    update crm_proyecto_tarea_comentario_notificado set leido = now() where leido is null and id_rh_empleado = p_id_rh_empleado;
    get diagnostics v_rows = row_count; v_total := v_total + v_rows;
    update doc_compra_comentario_notificado set leido = now() where leido is null and id_rh_empleado = p_id_rh_empleado;
    get diagnostics v_rows = row_count; v_total := v_total + v_rows;
    update doc_venta_comentario_notificado set leido = now() where leido is null and id_rh_empleado = p_id_rh_empleado;
    get diagnostics v_rows = row_count; v_total := v_total + v_rows;
    update frm_informacion_comentario_notificado set leido = now() where leido is null and id_rh_empleado = p_id_rh_empleado;
    get diagnostics v_rows = row_count; v_total := v_total + v_rows;
    update pe_alumno_comentario_notificado set leido = now() where leido is null and id_rh_empleado = p_id_rh_empleado;
    get diagnostics v_rows = row_count; v_total := v_total + v_rows;
    update pe_alumno_incidencia_notificado set leido = now() where leido is null and id_rh_empleado = p_id_rh_empleado;
    get diagnostics v_rows = row_count; v_total := v_total + v_rows;
    return v_total;
end;
$$;
