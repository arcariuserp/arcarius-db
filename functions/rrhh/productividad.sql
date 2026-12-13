/*
funcion para obtener los kpi de productividad de un empleado
*/

create function rrhh.productividad(_id_rh_empleado bigint) returns jsonb
	language plpgsql
as $$
declare
begin
	--==================================================================================================================
	-- Fecha: 2022-05-01
	-- Nombre: Jose Angeles
	-- Observaciones: Funcion para determinar los kpi que se mostraran en los tableros de empleados
	--==================================================================================================================
	return (
		select
			array_to_json(array_agg(row_to_json(datos)))
		from (
			select 'KPI Productividad' as descripcion, '100 %' as valor
			union all
			select
				'KPI Asistencia' as descripcion,
				((current_date - nom_periodo.fecha_inicial + 1) / case when count(nom_registro.id) <= 0 then 1 else count(nom_registro.id) end) * 100 || ' %' as valor
			from nom_periodo
				inner join con_periodo
					on con_periodo.id = nom_periodo.id_con_periodo
					and con_periodo.ejercicio = extract(year from current_date)
				left join nom_registro
					on nom_registro.id_rh_empleado = _id_rh_empleado
					and nom_registro.entra::date >= nom_periodo.fecha_inicial
					and nom_registro.sale::date <= nom_periodo.fecha_final
					and nom_registro.id_nom_registro_estatus in(1,9,10,13)
			where
				current_date between nom_periodo.fecha_inicial and nom_periodo.fecha_final
			group by
				nom_periodo.id
			union all
			select
				'KPI Puntualidad' as descripcion,
				case
					when sum(case when nom_registro.retardo > 0 then 1 else 0 end) <= 0 then '100 %'
					when sum(case when nom_registro.retardo > 0 then 1 else 0 end)  = 1 then '66 %'
					when sum(case when nom_registro.retardo > 0 then 1 else 0 end)  = 2 then '33 %'
					when sum(case when nom_registro.retardo > 0 then 1 else 0 end) >= 3 then '0 %'
				else '0 %'
				end valor
			from nom_periodo
				inner join con_periodo
					on con_periodo.id = nom_periodo.id_con_periodo
					and con_periodo.ejercicio = extract(year from current_date)
				left join nom_registro
					on nom_registro.id_rh_empleado = _id_rh_empleado
					and nom_registro.entra::date >= nom_periodo.fecha_inicial
					and nom_registro.sale::date <= nom_periodo.fecha_final
					and nom_registro.id_nom_registro_estatus in(1,9,10,13)
			where
				current_date between nom_periodo.fecha_inicial and nom_periodo.fecha_final
			group by
				nom_periodo.id
			union all
			select
				'Actividades Abiertas' descripcion,
				count(id) || '' valor
			from crm_actividad
			where
				id_rh_empleado = 1
				and id_doc_estatus not in(24)
		) datos
	);
end;
$$;