-- Rollback: V20261018_01__capacitacion_archivos_empleado
-- Description: Revierte los cambios de la migracion de archivos de capacitacion.

drop function if exists rrhh.get_capacitacion_archivos(bigint);

create or replace function rrhh.get_capacitaciones_perfil(_id_rh_empleado bigint) returns jsonb
	language plpgsql
as $$
declare
    Respuesta jsonb;
begin
    select
        array_to_json(array_agg(row_to_json(datos)))
    from (
        select
            rh_capacitacion.descripcion,
            rh_empleado_capacitacion.fecha,
            rh_empleado_capacitacion.puntos,
            encode(rh_empleado_capacitacion_imagen.thumbnail, 'base64') as thumbnail
        from public.rh_empleado_capacitacion
            inner join public.rh_capacitacion on rh_capacitacion.id = rh_empleado_capacitacion.id_rh_capacitacion
            inner join public.rh_empleado_capacitacion_imagen on rh_empleado_capacitacion_imagen.id_rh_empleado_capacitacion = rh_empleado_capacitacion.id
        where id_rh_empleado = _id_rh_empleado
        order by fecha
    ) as datos
    into Respuesta;

    return Respuesta;
end;
$$;
