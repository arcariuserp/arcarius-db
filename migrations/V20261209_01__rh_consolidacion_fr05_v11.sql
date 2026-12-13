-- PostgreSQL 13+. Requiere los campos de origen FR05 y sale_comida/regresa_comida en nom_registro.
begin;
set local lock_timeout = '10s';

-- Consolida solo el FR05 seleccionado. El rango es de fechas de inicio de turno.
create or replace function rrhh.get_dispositivo_importar_v11(
    p_dispositivo bigint, p_fecha_inicial date, p_fecha_final date,
    p_zona_respaldo text default null, p_tolerancia interval default interval '1 hour'
) returns table (jornadas_nuevas bigint, jornadas_actualizadas bigint,
                 marcaciones_aplicadas bigint, marcaciones_pendientes bigint)
language plpgsql
set lock_timeout = '5s'
as $$
begin
    if p_dispositivo is null or p_dispositivo <= 0 or p_fecha_inicial is null
        or p_fecha_final is null or p_fecha_final < p_fecha_inicial
        or p_tolerancia is null or p_tolerancia < interval '0' or p_tolerancia >= interval '1 day' then
        raise exception 'Dispositivo, fechas o tolerancia de marcaciones no válidos' using errcode = '22023';
    end if;
    if p_zona_respaldo is not null and not exists (
        select 1 from pg_timezone_names where name = p_zona_respaldo
    ) then
        raise exception 'Zona horaria de respaldo no válida: %', p_zona_respaldo using errcode = '22023';
    end if;

    -- Sin llave única por jornada: evita dos escritores consolidando la misma fecha a la vez.
    lock table nom_dispositivo_registro, nom_registro in share row exclusive mode;

    return query
    with crudas as (
        select r.id, r.id_rh_empleado as empleado, r.fecha_registro_origen as instante,
               r.direccion_origen as direccion
        from nom_dispositivo_registro r
        where r.id_nom_dispositivo = p_dispositivo
          and r.procesado is not true and r.id_registro_origen is not null
          and r.fecha_registro_origen >= (p_fecha_inicial - 2)::timestamp at time zone 'UTC'
          and r.fecha_registro_origen < (p_fecha_final + 4)::timestamp at time zone 'UTC'
          and r.resultado_origen = 1 and r.persona_desconocida is not true
    ), personas as (
        select e.id as empleado, coalesce(tz.name, p_zona_respaldo) as zona
        from (select distinct c.empleado from crudas c) ids
        join rh_empleado e on e.id = ids.empleado
        left join sistema.zona_horaria z on z.id = e.id_zona_horaria
        left join pg_timezone_names tz on tz.name = z.descripcion
    ), checadas as (
        select c.*, p.zona, (c.instante at time zone coalesce(p.zona, 'UTC'))::date as fecha_local
        from crudas c left join personas p on p.empleado = c.empleado
    ), horarios as (
        select p.empleado, p.zona, h.*
        from personas p
        join rh_empleado_horario h on h.id_rh_empleado = p.empleado
        where p.zona is not null
          and not exists (
              select 1 from rh_empleado_horario otro
              where otro.id_rh_empleado = h.id_rh_empleado and otro.id <> h.id
          )
    ), plan_local as (
        select h.empleado, h.zona, d.dia::date as jornada, s.inicio, s.fin, s.comida_inicio, s.comida_fin,
               d.dia::date + s.inicio as inicio_local,
               d.dia::date + s.fin + case when s.fin < s.inicio then interval '1 day' else interval '0' end as fin_local,
               d.dia::date + s.comida_inicio
                 + case when s.fin < s.inicio and s.comida_inicio < s.inicio then interval '1 day' else interval '0' end as comida_desde,
               d.dia::date + s.comida_fin
                 + case when s.fin < s.inicio and s.comida_fin < s.inicio then interval '1 day' else interval '0' end as comida_hasta
        from horarios h
        cross join generate_series((p_fecha_inicial - 1)::timestamp, (p_fecha_final + 1)::timestamp, interval '1 day') d(dia)
        join lateral (values
            (1, h.jornada_lunes_inicia, h.jornada_lunes_termina, h.comida_lunes_inicia, h.comida_lunes_termina),
            (2, h.jornada_martes_inicia, h.jornada_martes_termina, h.comida_martes_inicia, h.comida_martes_termina),
            (3, h.jornada_miercoles_inicia, h.jornada_miercoles_termina, h.comida_miercoles_inicia, h.comida_miercoles_termina),
            (4, h.jornada_jueves_inicia, h.jornada_jueves_termina, h.comida_jueves_inicia, h.comida_jueves_termina),
            (5, h.jornada_viernes_inicia, h.jornada_viernes_termina, h.comida_viernes_inicia, h.comida_viernes_termina),
            (6, h.jornada_sabado_inicia, h.jornada_sabado_termina, h.comida_sabado_inicia, h.comida_sabado_termina),
            (7, h.jornada_domingo_inicia, h.jornada_domingo_termina, h.comida_domingo_inicia, h.comida_domingo_termina)
        ) s(dia_iso, inicio, fin, comida_inicio, comida_fin) on s.dia_iso = extract(isodow from d.dia)
        where s.inicio <> s.fin
    ), plan as (
        select p.*,
               p.inicio_local at time zone p.zona as entrada_prevista,
               p.fin_local at time zone p.zona as salida_prevista,
               case when p.inicio_local < p.comida_desde and p.comida_desde < p.comida_hasta
                         and p.comida_hasta < p.fin_local then p.comida_desde at time zone p.zona end as pausa_prevista,
               case when p.inicio_local < p.comida_desde and p.comida_desde < p.comida_hasta
                         and p.comida_hasta < p.fin_local then p.comida_hasta at time zone p.zona end as regreso_previsto
        from plan_local p
    ), opciones as (
        select c.id, c.empleado, c.instante, p.jornada, a.tipo, coalesce(c.direccion, 0) <> 0 as explicita,
               dense_rank() over (
                   partition by c.id order by
                   case when coalesce(c.direccion, 0) = 0
                        then abs(extract(epoch from (c.instante - a.esperado))) else 0 end
               ) as preferencia
        from checadas c join plan p on p.empleado = c.empleado
          and c.instante between p.entrada_prevista - p_tolerancia and p.salida_prevista + p_tolerancia
        cross join lateral (values (1, p.entrada_prevista), (2, p.pausa_prevista),
                                   (3, p.regreso_previsto), (4, p.salida_prevista)) a(tipo, esperado)
        where c.direccion = a.tipo
           or (coalesce(c.direccion, 0) = 0 and c.instante between a.esperado - p_tolerancia and a.esperado + p_tolerancia)
    ), mejores as (
        select o.*, count(*) over (partition by o.id) as alternativas
        from opciones o where o.preferencia = 1
    ), unicas as (
        select m.*, bool_or(m.explicita) over (partition by m.empleado, m.jornada, m.tipo) as tiene_explicita
        from mejores m where m.alternativas = 1 and m.jornada between p_fecha_inicial and p_fecha_final
    ), seleccion as (
        select empleado, jornada, tipo, min(instante) as instante
        from unicas
        where explicita or not tiene_explicita
        group by empleado, jornada, tipo
        having count(*) = 1
    ), evidencias as (
        select s.empleado, s.jornada,
               max(s.instante) filter (where s.tipo = 1) as entra,
               max(s.instante) filter (where s.tipo = 2) as sale_comida,
               max(s.instante) filter (where s.tipo = 3) as regresa_comida,
               max(s.instante) filter (where s.tipo = 4) as sale
        from seleccion s group by s.empleado, s.jornada
    ), destino as (
        select e.empleado, e.jornada, p.zona, p.inicio, p.fin, r.id,
               coalesce(r.entra, e.entra) as entra, coalesce(r.sale_comida, e.sale_comida) as sale_comida,
               coalesce(r.regresa_comida, e.regresa_comida) as regresa_comida, coalesce(r.sale, e.sale) as sale,
               row(r.entra, r.sale_comida, r.regresa_comida, r.sale)
                   is distinct from row(coalesce(r.entra, e.entra), coalesce(r.sale_comida, e.sale_comida),
                                        coalesce(r.regresa_comida, e.regresa_comida), coalesce(r.sale, e.sale)) as cambia
        from evidencias e join plan p on p.empleado = e.empleado and p.jornada = e.jornada
        cross join lateral (
            select count(*) as cantidad, min(reg.id) as id
            from nom_registro reg
            where reg.id_rh_empleado = e.empleado
              and coalesce(reg.fecha, (reg.entra at time zone p.zona)::date) = e.jornada
        ) encontrados
        left join nom_registro r on r.id = encontrados.id
        where encontrados.cantidad <= 1
          and (r.id is null or (
              r.id_nom_nomina is null and r.id_doc_estatus = 1 and r.id_nom_registro_estatus = 1
              and (r.zona_horaria is null or r.zona_horaria = p.zona)
          ))
    ), validos as (
        select d.* from destino d
        where d.entra is not null
          and (d.sale_comida is null or d.sale_comida > d.entra)
          and (d.regresa_comida is null or d.regresa_comida > coalesce(d.sale_comida, d.entra))
          and (d.sale is null or d.sale > coalesce(d.regresa_comida, d.sale_comida, d.entra))
    ), nuevas as (
        insert into nom_registro (id_rh_empleado, fecha, zona_horaria, entra, sale_comida, regresa_comida, sale,
                                  horario_entrada, horario_salida, id_nom_turno)
        select v.empleado, v.jornada, v.zona, v.entra, v.sale_comida, v.regresa_comida, v.sale, v.inicio, v.fin, 1
        from validos v where v.id is null
        returning id_rh_empleado, fecha
    ), actualizadas as (
        update nom_registro r
        set fecha = coalesce(r.fecha, v.jornada), zona_horaria = coalesce(r.zona_horaria, v.zona),
            entra = v.entra, sale_comida = v.sale_comida, regresa_comida = v.regresa_comida, sale = v.sale
        from validos v
        where r.id = v.id and v.cambia
        returning r.id_rh_empleado, r.fecha
    ), guardadas as (
        select n.id_rh_empleado as empleado, n.fecha as jornada from nuevas n
        union all select a.id_rh_empleado, a.fecha from actualizadas a
        union all select v.empleado, v.jornada from validos v where v.id is not null and not v.cambia
    ), aplicadas as (
        update nom_dispositivo_registro r set procesado = true
        from unicas u
        join seleccion s on s.empleado = u.empleado and s.jornada = u.jornada and s.tipo = u.tipo and s.instante = u.instante
        join guardadas g on g.empleado = u.empleado and g.jornada = u.jornada
        join validos v on v.empleado = u.empleado and v.jornada = u.jornada
        where r.id = u.id and (u.explicita or not u.tiene_explicita)
          and u.instante = case u.tipo when 1 then v.entra when 2 then v.sale_comida when 3 then v.regresa_comida else v.sale end
        returning r.id
    )
    select (select count(*) from nuevas), (select count(*) from actualizadas), (select count(*) from aplicadas),
           (select count(*) from checadas c
            where not exists (select 1 from aplicadas a where a.id = c.id)
              and (exists (select 1 from mejores m where m.id = c.id and m.jornada between p_fecha_inicial and p_fecha_final)
                   or (c.fecha_local between p_fecha_inicial and p_fecha_final
                       and not exists (select 1 from mejores m where m.id = c.id and m.alternativas = 1))));
end;
$$;

-- Las marcaciones del FR05 son responsabilidad de rrhh.get_dispositivo_importar_v11.
-- Se conserva el procedimiento anterior para los lectores y archivos legacy.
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

commit;
