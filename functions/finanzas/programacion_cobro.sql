/*
funcion para listar las facturas de venta que se encuentran en estatus de programacion de cobro, para poder generar 
el movimiento financiero de cobro a cliente.
*/

create or replace function finanzas.programacion_cobro(_id_rh_empleado bigint, _id_conf_empresa bigint, _referencia character varying) returns json
	language plpgsql
as $$
DECLARE
    Resultado json;
	Columns json;
	fecha1 date;
	fecha2 date;
	_CADENA_0 TEXT := '';
	ContadorMonedas integer := 0;
	Registro record;
BEGIN
	--================================================================================================
	-- Obtenemos las fechas minimas y maximas de las OC y gastos
	--================================================================================================
	select
		into fecha1, fecha2, ContadorMonedas
		current_date minimo, coalesce(max(fecha_cobro), current_date) maximo, count(distinct id_fin_moneda) monedas
	from (
		select
  			doc_venta_encabezado.id,
  			(cliente.nombre || ' ' || cliente.paterno || ' ' || cliente.materno) as nombre,
  			(doc_tipo.prefijo || lpad(doc_venta_encabezado.folio::varchar, 7, '0')) as folios,
  			case when fin_programacion_cobros.cobro is null then
  				(doc_venta_encabezado.fecha + (doc_venta_encabezado.dias || ' days')::interval)::date
  			else
  				fin_programacion_cobros.cobro
  			end::date as fecha_cobro,
  			doc_venta_encabezado.ordencompra,
  			doc_venta_encabezado.id_fin_moneda
  		from public.doc_venta_encabezado
  			inner join public.cliente on cliente.id = doc_venta_encabezado.id_cliente
  			inner join public.doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo
  			inner join public.doc_estatus on doc_estatus.id = doc_venta_encabezado.id_doc_estatus
			inner join public.doc_venta_estatus on doc_venta_estatus.id_doc_venta_encabezado = doc_venta_encabezado.id and doc_venta_estatus.id_doc_estatus = doc_venta_encabezado.id_doc_estatus
  			left join public.fin_programacion_cobros on
  				fin_programacion_cobros.id_doc_venta_encabezado = doc_venta_encabezado.id
  				and fin_programacion_cobros.id_doc_estatus = 27
			left join (
	            select id_doc_venta_encabezado, sum(importe) importe from public.fin_movimiento_venta_referencia group by id_doc_venta_encabezado
			) fin_movimiento_venta_referencia on fin_movimiento_venta_referencia.id_doc_venta_encabezado = doc_venta_encabezado.id
  		where
  			doc_tipo.id_doc_tipo_comprobante = 3
        	and doc_venta_encabezado.id_doc_estatus in(
        		select array_a_registro::bigint
        		from array_a_registro(cast('{' || (select cadena::varchar from public.cfg_documento where id = 271) || '}' as varchar[]))
        	)
  		group by
  			doc_venta_encabezado.id,
  			cliente.id,
  			fin_programacion_cobros.id,
  			doc_estatus.descripcion,
			doc_venta_estatus.id,
  			doc_tipo.prefijo,
  			fin_programacion_cobros.importe,
  			fin_programacion_cobros.cobro,
  			fin_programacion_cobros.id,
  			doc_tipo.id_doc_tipo_comprobante_sat
	) as tempo
	where
		upper(nombre || folios || ordencompra) like upper('%' || _referencia || '%');
	--==================================================================================================================
	-- Validamos que tengamos tipo de cambio de la moneda distinta a la local
	--==================================================================================================================
	if ContadorMonedas > 1 then
		if(coalesce((select count(id) from public.fin_moneda_valor where fecha between (current_date - '4 days'::interval) and current_date and id_fin_moneda not in (select valor from cfg_documento where id = 289)), 0) = 0) then
			raise exception SQLSTATE 'E0002' using
				message = 'Recuerda capturar el tipo de cambio del dia, de lo contrario los documentos en Moneda Extranjera no se toman en cuenta' ||
					E'\nAccion: Ve al modulo de tesorería, tipo de cambio.';
			return false;
		end if;
	end if;
	--==================================================================================================================
	for Registro in
		select
			distinct case when fin_programacion_cobros.cobro is null then
				(doc_venta_encabezado.fecha + (doc_venta_encabezado.dias || ' days')::interval)::date
			else
				fin_programacion_cobros.cobro
			end::date as fecha
		from public.doc_venta_encabezado
			inner join public.doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo
			left join public.fin_programacion_cobros on
				fin_programacion_cobros.id_doc_venta_encabezado = doc_venta_encabezado.id
				and fin_programacion_cobros.id_doc_estatus = 27
		where
			doc_tipo.id_doc_tipo_comprobante = 3
			and doc_venta_encabezado.id_doc_estatus in(
				select array_a_registro::bigint
				from array_a_registro(cast('{' || (select cadena::varchar from public.cfg_documento where id = 271) || '}' as varchar[]))
			)
	loop
		_CADENA_0 := _CADENA_0 || ' case when fecha_cobro::date = (''' || to_char(Registro.fecha, 'yyyy-MM-dd') || ''')::date then ' ||
		' total else 0 end "' || to_char(Registro.fecha, 'dd/MM/yyyy') || '",';
	end loop;
	_CADENA_0 := _CADENA_0 || ',';
	raise notice '_CADENA_0: %', _CADENA_0;
	raise notice '_referencia: %', _referencia;
	--================================================================================================
	execute
	    'select json_agg(row_to_json(datos))
	     from(
			select
				tempo.*,
				' || replace(_CADENA_0, ',,', '') || '
			from (
				select
                    doc_venta_encabezado.id,
                    doc_venta_encabezado.id_cliente,
                    coalesce(fin_programacion_cobros.id, -1) as id_programa,
                    (cliente.nombre || '' '' || cliente.paterno || '' '' || cliente.materno) as nombre,
                    (doc_tipo.prefijo || lpad(doc_venta_encabezado.folio::varchar, 7, ''0'')) as folio,
                    doc_estatus.descripcion estatus,
                    doc_estatus.color estatus_color,
                    doc_venta_encabezado.fecha::date as fecha,
                    case when fin_programacion_cobros.cobro is null then
                        (doc_venta_estatus.fecha::date + (doc_venta_encabezado.dias || '' days'')::interval)::date
                    else
                        fin_programacion_cobros.cobro
                    end::date as fecha_cobro,
                    doc_venta_encabezado.ordencompra referencia,
                    sum((sp_doc_venta_encabezado_saldo(doc_venta_encabezado.id)) * case when doc_tipo.id_doc_tipo_afecta is null then 1 else -1 end) as total,
                    coalesce(fin_programacion_cobros.importe, 0) as autorizado,
                    case when ((doc_venta_encabezado.fecha + (doc_venta_encabezado.dias || '' days'')::interval)::date - current_date) > 0 then
					    ''<span style="color: black; white-space: nowrap;"><i class="fa-solid fa-up-long"></i> '' || (doc_venta_encabezado.fecha + (doc_venta_encabezado.dias || '' days'')::interval)::date - current_date || ''</span>''
					else
					    ''<span style="color: red; white-space: nowrap;"><i class="fa-solid fa-down-long"></i> '' || (doc_venta_encabezado.fecha + (doc_venta_encabezado.dias || '' days'')::interval)::date - current_date || ''</span>''
					end as dias,
                    fin_moneda.simbolo2 as moneda,
                    (case when doc_venta_encabezado.id_fin_moneda not in(select valor from cfg_documento where id = 289) then (select valor from fin_moneda_valor where fecha = current_date and id_fin_moneda = doc_venta_encabezado.id_fin_moneda ) else 1 end) "Tipo Cambio",
                    sum((sp_doc_venta_encabezado_saldo(doc_venta_encabezado.id)) * case when doc_tipo.id_doc_tipo_afecta is null then 1 else -1 end) *
                    (case when doc_venta_encabezado.id_fin_moneda not in(select valor from cfg_documento where id = 289) then (select valor from fin_moneda_valor where fecha = current_date and id_fin_moneda = doc_venta_encabezado.id_fin_moneda ) else 1 end) "Importe Pesos"
                from doc_venta_encabezado
                    inner join doc_estatus on doc_estatus.id = doc_venta_encabezado.id_doc_estatus
                    inner join fin_moneda on fin_moneda.id = doc_venta_encabezado.id_fin_moneda
                    inner join cliente on cliente.id = doc_venta_encabezado.id_cliente
                    inner join doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo
                    inner join doc_venta_estatus on doc_venta_estatus.id_doc_venta_encabezado = doc_venta_encabezado.id and doc_venta_estatus.id_doc_estatus = doc_venta_encabezado.id_doc_estatus
                    left join fin_programacion_cobros on
                        fin_programacion_cobros.id_doc_venta_encabezado = doc_venta_encabezado.id
                        and fin_programacion_cobros.id_doc_estatus = 27
                where
                    doc_tipo.id_doc_tipo_comprobante = 3
                    and doc_venta_encabezado.id_doc_estatus in(select array_a_registro::bigint from array_a_registro(cast(''{'' || (select cadena::varchar from cfg_documento where id = 271) || ''}'' as varchar[])) )
                group by
                    doc_venta_encabezado.id,
                    fin_moneda.id,
                    cliente.id,
                    doc_estatus.id,
                    fin_programacion_cobros.id,
                    doc_venta_estatus.id,
                    doc_tipo.prefijo,
                    fin_programacion_cobros.importe,
                    fin_programacion_cobros.cobro,
                    fin_programacion_cobros.id,
                    doc_tipo.id_doc_tipo_comprobante_sat
            ) as tempo
            where
                coalesce(nombre, '''') || coalesce(folio, '''') || coalesce(referencia, '''') ilike ''%' || _referencia || '%''
            order by
                case when id_programa > 0 then 1 else -1 end desc,
                fecha_cobro asc,
                nombre
        ) datos
		'
	into Resultado;
	--==================================================================================================================
	-- Creamos la configuracion de las columnas
	--==================================================================================================================
	select
	    json_agg(row_to_json(datos))
    from (
        select
            key as name,
            key as prop,
            key ilike 'nombre' as frozen,
            case
                when key ilike 'nombre' then 300
                when key ilike 'referencia' then 300
                else 100
            end as width,
            case
                when key ilike '%referencia%' then 'varchar'
                when value ~ '^[0-9]+$' then 'number'
                when value ~ '^(-)?[1-9]\d*(\.\d+)?$' then 'number'
                when value ~ '(\d{4}-\d{2}-\d{1,2})' then 'date'
                when value ~ '^(?=.*[a-zA-Z])' then 'varchar'
                else 'varchar'
            end as type
        from json_each_text(
            (
            select json_array_elements (Resultado) limit 1
            )
        )
        where
            key not in('id', 'id_cliente', 'id_programa', 'estatus_color')
    ) datos
	into Columns;
	--==================================================================================================================
	-- Creamos la configuracion del Componente que se devolvera
	--==================================================================================================================
	return json_build_object(
        'datos', coalesce(Resultado, '[]'),
        'columnas', Columns
    );
END;
$$;