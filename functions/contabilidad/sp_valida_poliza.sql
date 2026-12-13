/*
Validacion y correccion de poliza contable antes de aplicar
*/

create function sp_valida_poliza(_id_con_poliza_encabezado bigint) returns boolean
	language plpgsql
as $$
declare
	_conteo integer;
	_cargo numeric := 0.00;
	_abono numeric := 0.00;
	_ColectivaCantidad integer;
	_ColectivaRelacion integer;
	_Tabla varchar;
	v_excedido record;
begin
    --==================================================================================================================
    -- Revisaos configuracion para validar polizas contable
    --==================================================================================================================
    if(select valor = 0 from cfg_documento where id = 26) then
        -- Al no requerir validacion simplemtente retornamos true para terminar la funcion
        return true;
    end if;
	--==================================================================================================================
	-- Si el estatus de Cierre = 2 = Cerrado, entonces se rechaza movimiento
	--==================================================================================================================
	if (select con_periodo_cierre.id_con_periodo_estatus
		from con_periodo_cierre
			inner join con_periodo on con_periodo.id = con_periodo_cierre.id_con_periodo
			inner join con_poliza_encabezado on
				con_poliza_encabezado.id = _id_con_poliza_encabezado
				and extract(year from con_poliza_encabezado.fecha) = con_periodo.ejercicio
				and con_poliza_encabezado.id_periodo = con_periodo_cierre.id_periodo
	   ) = 2 then
		raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">' ||
				'El Periodo Contable esta CERRADO!!!' ||
				'<br><font color=#8B0000><b>Posibles causas:</b></font> Deberas abrir periodo.' ||
				'</span>';
		return false;
	end if;
	--==================================================================================================================
	-- Validamos que las cuentas sean afectables
	--==================================================================================================================
	if ((select count (clasificacion)
		from con_poliza_detalle
		inner join con_catalogo on con_catalogo.id = con_poliza_detalle.id_con_catalogo
		where id_con_poliza_encabezado = _id_con_poliza_encabezado and clasificacion not in  (4)) > 0) then
            raise exception SQLSTATE 'E0003' using
                message = '<span style="font-size:14px">' ||
                    'Problemas al generar Poliza Contable, consulta a tu Departamento de Contabilidad!' ||
                    '<br><font color=#8B0000><b>Posibles causas:</b></font><br/>Una de las siguientes cuentas de la poliza no son afectable:<br/>' ||
                        (
                            select string_agg(con_catalogo.descripcion || ': ' || trim(to_char((con_poliza_detalle.cargo + con_poliza_detalle.abono), '9,999,999,999.00')), '<br/>')
                            from con_poliza_detalle
                            inner join con_catalogo on con_catalogo.id = con_poliza_detalle.id_con_catalogo
                            where id_con_poliza_encabezado = _id_con_poliza_encabezado and clasificacion not in (4)
                        )||
			        '</span>';
	end if;
	--==================================================================================================================
	-- Obtenemos variables
	--==================================================================================================================
	select
		into _conteo, _cargo, _abono
		count(id), sum(cargo), sum(abono)
	from con_poliza_detalle
	where
		id_con_poliza_encabezado = _id_con_poliza_encabezado;
	--==================================================================================================================
	-- Se registro un movimiento o ninguno, una poliza debe tener al menos 2 o mas movimientos
	--==================================================================================================================
	--if _conteo <= 1 then
	if false then
		raise exception SQLSTATE 'E0004' using
			message = '<span style="font-size:14px">' ||
				'Problemas al generar Poliza Contable, consulta a tu Departamento de Contabilidad!' ||
				'<br><font color=#8B0000><b>Posibles causas:</b></font> La cantidad de registro dentro de la poliza es igual o menor a 1.' ||
				'</span>';
		return false;
	end if;
	--==================================================================================================================
	-- Validacion vs Presupuesto para evitar sobregiros
	--
	--==================================================================================================================
    if ( select valor = 1 from cfg_documento where id = 261 ) then
        select
            contabilidad.get_saldo_cuenta(
                con_periodo.id,
                con_catalogo.cuenta,
                con_poliza_detalle.id_cc_catalogo,
                con_presupuesto.id_periodo,
                con_presupuesto.id_periodo
            ) as saldo,
            con_presupuesto.importe_ml,
            con_catalogo.cuenta,
            cc_catalogo.descripcion as centrocosto,
            rh_departamento.descripcion as departamento,
            fin_moneda.simbolo2 as moneda,
            con_presupuesto_clasifica.descripcion as clasifica,
            crm_proyecto.descripcion as proyecto
        from con_presupuesto
            inner join con_catalogo
                on con_catalogo.id = con_presupuesto.id_con_catalogo
                and con_catalogo.presupuestal = true
            inner join con_poliza_detalle on con_poliza_detalle.id_con_catalogo = con_catalogo.id
            inner join con_poliza_encabezado
                on con_poliza_encabezado.id = con_poliza_detalle.id_con_poliza_encabezado
                and extract(month from con_poliza_encabezado.fecha) = con_presupuesto.id_periodo
                and con_poliza_encabezado.id = _id_con_poliza_encabezado
            inner join con_periodo
                on con_periodo.id = con_presupuesto.id_con_periodo
                and con_periodo.ejercicio = extract(year from con_poliza_encabezado.fecha)
            inner join cc_catalogo on cc_catalogo.id = con_presupuesto.id_cc_catalogo
            inner join fin_moneda on fin_moneda.id = con_presupuesto.id_fin_moneda
            inner join con_presupuesto_clasifica on con_presupuesto_clasifica.id = con_presupuesto.id_con_presupuesto_clasifica
            left join rh_departamento on rh_departamento.id = con_presupuesto.id_rh_departamento
            left join crm_proyecto on crm_proyecto.id = con_presupuesto.id_crm_proyecto
        where
            con_presupuesto.id_cc_catalogo = con_poliza_detalle.id_cc_catalogo
        into v_excedido;
        if v_excedido.saldo > v_excedido.importe_ml then
            RAISE EXCEPTION SQLSTATE 'E0002'
                USING
                    message = format(
                        '<p style="font-size: 12px; font-weight:bold">El presupuesto de su cuenta %s, ha sido superado.</p>' ||
                        '<p><b>Presupuesto:</b> %s<br/><b>Acumulado:</b> %s<br/><b>Sobregiro:</b> %s</p>' ||
                        '<p><b>Centro Costo:</b> %s<br/><b>Departamento:</b> %s<br/><b>Moneda:</b> %s<br/><b>Clasifica:</b> %s<br/><b>Proyecto:</b> %s</p>',
                        v_excedido.cuenta,
                        trim(to_char(v_excedido.importe_ml, '9,999,999,990.0')),
                        trim(to_char(v_excedido.saldo, '9,999,999,990.0')),
                        trim(to_char(v_excedido.importe_ml - v_excedido.saldo, '9,999,999,990.0')),
                        v_excedido.centrocosto,
                        coalesce(v_excedido.departamento, 'NO Aplica'),
                        v_excedido.moneda,
                        v_excedido.clasifica,
                        coalesce(v_excedido.proyecto, '')
                    ),
                    detail = 'Este movimiento a provocada un sobregiro con respecto al presupuesto asignado.',
                    hint   = 'Ajustar el presupuesto con respecto a la cuenta y periodo.';
        end if;
    end if;
	--==================================================================================================================
	-- Validamos que las sumas de cargos y abonos seas iguales
	--==================================================================================================================
	if abs(_cargo - _abono) between 0.01 and 0.09 then
		update con_poliza_detalle set cargo = cargo - (_cargo - _abono)
		where
			id = (select id from con_poliza_detalle where id_con_poliza_encabezado = _id_con_poliza_encabezado and cargo > 0 limit 1);
	elseif abs(_cargo - _abono) > 0.09 then
		--==============================================================================================================
		-- Generamos tabla detalle para Identificar posible diferencia
		--==============================================================================================================
		with polizas as (
			select
				con_catalogo.cuenta,
				con_catalogo.descripcion,
				con_poliza_detalle.cargo,
				con_poliza_detalle.abono
			from con_poliza_detalle
				inner join con_catalogo on con_catalogo.id = con_poliza_detalle.id_con_catalogo
			where
				id_con_poliza_encabezado = _id_con_poliza_encabezado
		)
		select '<table style="border:0px solid black;border-collapse:collapse;" cellpadding=0 cellspacing=0>' || string_agg(registros, '') || '</table>'
		from
			(select
				'<tr>'
				|| '<td style="border:1px solid black;text-align:left;padding:2px;">' || cuenta || '</td>'
				|| '<td style="border:1px solid black;text-align:left;padding:2px;">' || descripcion || '</td>'
				|| '<td style="border:1px solid black;text-align:right;padding:2px;">' || to_char(cargo, '9,999,999,990D00') || '</td>'
				|| '<td style="border:1px solid black;text-align:right;padding:2px;">' || to_char(abono, '9,999,999,990D00') || '</td>'
				|| '</tr>' as registros
			from polizas
			union all
			select
				'<td/>'
				|| '<td style="border: 1px solid black; background:#ff5722;color:#ffffff;font-weight: bold; text-align: left;">Diferencia: ' || to_char(abs(_cargo - _abono), '9,999,999,990D00') || '</td>'
				|| '<td style="border: 1px solid black; background:#2196f3;color:#ffffff;font-weight: bold; text-align: right;">' || to_char(sum(cargo), '9,999,999,990D00') || '</td>'
				|| '<td style="border: 1px solid black; background:#2196f3;color:#ffffff;font-weight: bold; text-align: right;">' || to_char(sum(abono), '9,999,999,990D00') || '</td>'
			from polizas
		) as datos
		into _Tabla;
		--==============================================================================================================
		raise exception SQLSTATE 'E0005' using
			message = '<span style="font-size:14px">'
				|| 'Problemas al generar Poliza Contable, consulta a tu Departamento de Contabilidad!'
				|| '<br><font color=#8B0000><b>Posibles causas:</b></font> La suma de los cargos y abonos no son iguales.'
				|| _Tabla ||
				'</span>'
				|| '<br/><span style="font-size:14px">Si desea omitir la validacion puede desartivarla en configuracion [26]</span>';
		return false;
	end if;
	--==================================================================================================================
	-- Validamos que la poliza tengo numero y tipo
	--==================================================================================================================
	if (
		(select numero from con_poliza_encabezado where id = _id_con_poliza_encabezado) is null
		or (select id_con_poliza_tipo from con_poliza_encabezado where id = _id_con_poliza_encabezado) is null
		)
	then
		raise exception SQLSTATE 'E0005' using
			message = '<span style="font-size:14px">' ||
				'Problemas al generar Poliza Contable, consulta a tu Departamento de Contabilidad!' ||
				'<br><font color=#8B0000><b>Posibles causas:</b></font> La Poliza no tiene numero o tipo de poliza.' ||
				'</span>';
		return false;
	end if;
	--==================================================================================================================
	-- Validamos que las cuentas esten activas
	--==================================================================================================================
	if ((select count (con_poliza_detalle.id)
		from con_poliza_detalle
		inner join con_catalogo on con_catalogo.id = con_poliza_detalle.id_con_catalogo
		where id_con_poliza_encabezado = _id_con_poliza_encabezado and con_catalogo.activa = false) > 0) then
				raise exception SQLSTATE 'E0003' using
					message = '<span style="font-size:14px">' ||
						'Problemas al generar Poliza Contable, consulta a tu Departamento de Contabilidad!' ||
						'<br><font color=#8B0000><b>Posibles causas:</b></font> Una de las siguientes cuentas de la poliza no esta <span style="color:red"><b>Activa</b></span> ' ||
		(select string_agg('[' || con_catalogo.cuenta || '] ' || con_catalogo.descripcion, ',')
		from con_poliza_detalle
		inner join con_catalogo on con_catalogo.id = con_poliza_detalle.id_con_catalogo
		where id_con_poliza_encabezado = _id_con_poliza_encabezado and con_catalogo.activa = false)||
			'</span>';
		return false;
	end if;
	--==================================================================================================================
	-- Validamos que las cuentas coolectivas tengan una relacion
	--==================================================================================================================
	if (
	    select count(con_poliza_detalle.id) <> sum(
				case when id_proveedor is null then 0 else 1 end +
				case when id_cliente is null then 0 else 1 end +
				case when id_fin_concepto is null then 0 else 1 end +
				case when id_rh_empleado is null then 0 else 1 end +
				case when id_fin_banco is null then 0 else 1 end
			)
		from con_poliza_detalle
		inner join con_catalogo on con_catalogo.id = con_poliza_detalle.id_con_catalogo
		where id_con_poliza_encabezado = _id_con_poliza_encabezado and con_catalogo.colectiva = true
	) then
		    RAISE EXCEPTION SQLSTATE 'E0002'
                USING
                    message = format(
                        '<p style="font-size: 12px; font-weight:bold">Problemas al generar Poliza Contable, consulta a tu Departamento de Contabilidad!</p><br/>%s',
                        (
                        select
                            string_agg('[' || con_catalogo.cuenta || '] ' || con_catalogo.descripcion, '<br/>')
                        from con_poliza_detalle
                            inner join con_catalogo on con_catalogo.id = con_poliza_detalle.id_con_catalogo
                        where
                            id_con_poliza_encabezado = _id_con_poliza_encabezado
                            and con_catalogo.colectiva = true
                        )
                    ),
                    detail = '<b>Posibles causas:</b>Una de las cuentas colectivas no tiene asignada su relacion',
                    hint   = 'Corrige las fechas antes de guardar la incapacidad.';
	end if;
	--==================================================================================================================
	-- Validamos que las cuentas de Moneda Extranjera tenga Tipo de Cambio
	--==================================================================================================================
	if (
	    select count(con_poliza_detalle.id) <> sum(case when con_poliza_detalle.tc > 0 then 1 else 0 end)
		from con_poliza_detalle
		    inner join con_catalogo on con_catalogo.id = con_poliza_detalle.id_con_catalogo and con_catalogo.id_fin_moneda <> (select valor from cfg_documento where id = 289)
		where id_con_poliza_encabezado = _id_con_poliza_encabezado
	) then
	    RAISE EXCEPTION SQLSTATE 'E0002'
            USING
                message = format(
                    '<p style="font-size: 12px; font-weight:bold">Problemas al generar Poliza Contable, consulta a tu Departamento de Contabilidad</p><br/>%s',
                    (
                    select
                        string_agg('[' || con_catalogo.cuenta || '] ' || con_catalogo.descripcion || ' [' || fin_moneda.simbolo2 || ']', '<br/>')
                    from con_poliza_detalle
                        inner join con_catalogo on con_catalogo.id = con_poliza_detalle.id_con_catalogo
                        inner join fin_moneda on fin_moneda.id = con_catalogo.id_fin_moneda
                    where
                        id_con_poliza_encabezado = _id_con_poliza_encabezado
                        and con_catalogo.id_fin_moneda <> (select valor from cfg_documento where id = 289)
                        and con_poliza_detalle.tc = 0
                    )
                ),
                detail = 'Alguno de los registros no tiene asignado un Tipo de Cambio.',
                hint   = 'Corrige los tipo de cambio.';
	end if;
	--==================================================================================================================
	return true;
end;
$$;

alter function sp_valida_poliza(bigint) owner to "SuperUser";

