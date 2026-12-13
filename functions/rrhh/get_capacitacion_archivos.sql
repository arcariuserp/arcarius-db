/**
* Function: rrhh.get_capacitacion_archivos
* Description: Obtenemos los archivos/imágenes de una capacitación de empleado
* Parameters:
*   _id_rh_empleado_capacitacion: ID del registro rh_empleado_capacitacion
* Returns: JSONB con el listado de archivos
*/
create or replace function rrhh.get_capacitacion_archivos(_id_rh_empleado_capacitacion bigint) returns jsonb
	language plpgsql
as $$
declare
    Respuesta jsonb;
begin
    select
        array_to_json(array_agg(row_to_json(datos)))
    from (
        select
            id,
            descripcion,
            nombre,
            encode(thumbnail, 'base64') as tumbnail,
            lower(substring(nombre from '\.([^.]+)$')) as extension
        from public.rh_empleado_capacitacion_imagen
        where id_rh_empleado_capacitacion = _id_rh_empleado_capacitacion
        order by id
    ) as datos
    into Respuesta;

    return Respuesta;
end;
$$;
