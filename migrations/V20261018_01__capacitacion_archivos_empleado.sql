-- Migration: V20261018_01__capacitacion_archivos_empleado
-- Description: Soporte para listar y descargar archivos/imagenes de capacitaciones de empleados.
-- Author: Devin
-- Date: 2026-10-18

-- Modificamos la funcion de listado de capacitaciones para incluir el id del registro
-- y evitar duplicados cuando una capacitacion tiene multiples archivos.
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

    return Respuesta;
end;
$$;

-- Nueva funcion para obtener los archivos de una capacitacion de empleado.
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
            encode(thumbnail, 'base64') as thumbnail,
            lower(substring(nombre from '\.([^.]+)$')) as extension
        from public.rh_empleado_capacitacion_imagen
        where id_rh_empleado_capacitacion = _id_rh_empleado_capacitacion
        order by id
    ) as datos
    into Respuesta;

    return Respuesta;
end;
$$;
