/*
Funcion para procesar la información importada desde los dispositivos biometricos.
Se obtiene la data y se almacena en "nom_dispositivo_registro_original", información completa desde dispositivo
Se procesa y copia a la tabla "nom_dispositivo_registro" que solo necesita identificador del dispositivo,
 empleado y fecha con hora
*/

create or replace function _sp_nom_dispositivo_importar() returns numeric
	language plpgsql
as $$
DECLARE
	_RESPUESTA NUMERIC := 1;
BEGIN
    --==================================================================================================================
    -- Nombre: jose Angeles
    -- Fecha: 2024-08-28
    -- Obervaciones: Funcion para procesar la información importada desde los dispositivos biometricos.
    -- Se obtiene la data y se almacena en "nom_dispositivo_registro_original", información completa desde dispositivo
    -- Se procesa y copia a la tabla "nom_dispositivo_registro" que solo necesita identificador del dispositivo,
    -- empleado y fecha con hora
    --==================================================================================================================
    insert into nom_dispositivo_registro(id_rh_empleado, id_nom_dispositivo, registro)
    select id_rh_empleado::bigint, 1, time_second from nom_dispositivo_registro_original;
    --==================================================================================================================
	-- Una vez importados los registros desde los reloj checador, se procede a procesamiento segun las reglas de empresa
	--==================================================================================================================
	insert into nom_registro(id_rh_empleado, entra, sale, horas, id_nom_registro_estatus, id_nom_turno)
    with datos as (
        select
            empleados.id_rh_empleado,
            entradas.registro as entra,
            coalesce(salidas.registro, entradas.registro + '8 Hours'::interval) as sale,
            extract(hours from (coalesce(salidas.registro, entradas.registro + '8 Hours'::interval) - entradas.registro)) as horas,
            1 as id_nom_registro_estatus,
            1 as id_nom_turno,
		    lag(entradas.registro) OVER (PARTITION BY empleados.id_rh_empleado ORDER BY entradas.registro ) AS registro_anterior
        from (
            select
                distinct id_rh_empleado
            from nom_dispositivo_registro
            where
                procesado = false
                and fecha_registro_origen is null
                and id_registro_origen is null
            ) empleados
            inner join (
                select
                    distinct on(id_rh_empleado, registro)
                    id_rh_empleado,
                    registro
                from nom_dispositivo_registro
                where
                    procesado = false
                    and fecha_registro_origen is null
                    and id_registro_origen is null
                    and registro::time between '06:00' and '09:59:59'
            ) entradas on entradas.id_rh_empleado = empleados.id_rh_empleado
            left join (
                select
                    distinct on(id_rh_empleado, registro)
                    id_rh_empleado,
                    registro
                from nom_dispositivo_registro
                where
                    procesado = false
                    and fecha_registro_origen is null
                    and id_registro_origen is null
                    and registro::time between '10:00' and '20:00'
            ) salidas
                on salidas.id_rh_empleado = empleados.id_rh_empleado
                and salidas.registro::date = entradas.registro::date
        order by
            empleados.id_rh_empleado,
            entradas.registro,
            salidas.registro
	)
    select
        id_rh_empleado, entra, sale, horas, id_nom_registro_estatus, id_nom_turno
    from datos
    where
        registro_anterior IS NULL
        OR entra - registro_anterior > interval '10 seconds';
	--==================================================================================================================
	-- Ajustamos los registros como procesados
	--==================================================================================================================
	update nom_dispositivo_registro set procesado = true
    where procesado = false and fecha_registro_origen is null and id_registro_origen is null;
	--==================================================================================================================
	return _respuesta;
END;
$$;