/**
* Function: rrhh.get_capacitaciones_perfil
* Description: Obtenemos listado de capacitaciones con respecto a un empleado seleccionado
* Parameters:
*   _id_rh_empleado: ID del empleado
*   Returns: JSONB con el listado de capacitaciones
*/
create or replace function rrhh.get_capacitaciones_perfil(_id_rh_empleado bigint) returns jsonb
	language plpgsql
as $$
declare
    Respuesta jsonb;
begin
    --==================================================================================================================
    -- Fecha: 2026-10-18
    -- Nombre: Jose Angeles
    -- Observaciones: Obtenemos listado de capacitaciones con respecto a un empleado seleccionado
    -- la tabla rh_empleado_capacitacion_imagen tiene las columnas archivo(byeta) y nombre(varchar)
    -- con las cuales pueden descargar el archivo
    --==================================================================================================================
    select
        array_to_json(array_agg(row_to_json(datos)))
    from (
        select
            rh_empleado_capacitacion.id,
            rh_capacitacion.descripcion,
            rh_empleado_capacitacion.fecha,
            rh_empleado_capacitacion.puntos
        from public.rh_empleado_capacitacion
            inner join public.rh_capacitacion on rh_capacitacion.id = rh_empleado_capacitacion.id_rh_capacitacion
        where id_rh_empleado = _id_rh_empleado
        order by fecha
    ) as datos
    into Respuesta;
    --==================================================================================================================
    return Respuesta;
end;
$$;