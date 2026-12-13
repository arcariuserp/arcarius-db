/*
funcion para la geneacion de archivo XML de recepcion de pagos, version 2.0, para el SAT
este se envia al PAc para el timbrado y el resultado de almacena dentro de la taba fin_movimiento_recepcion_pago
*/

create or replace function stp_cfdi_recepcion_pago_xml20(_id_fin_movimiento_encabezado bigint) returns text
	language plpgsql
as $$
DECLARE
    Registro record;
    _Emisor xml;
	_Receptor xml;
	_Conceptos xml;
	_Documentos xml;
	_ImpuestosP xml;
	_Relacionados xml;
	_ComplementoPagos xml;
	_Totales xml;
	_Comprobante text;
	_ComplementoPago numeric := 1.00;
	_MontoTotalPagos numeric := 0.00;
BEGIN
	--==================================================================================================================
	-- Nombre: Jose Angeles
	-- Fecha: 2023-01-15
	-- Observaciones: Se realizan ajustes de acuerdo con la documentación técnica que da origen a la revisión A, por
	-- parte del SAT
	--==================================================================================================================
	-- Variables globales
	--==================================================================================================================
	select
		doc_tipo.prefijo,
		fin_movimiento_encabezado.folio,
		fin_moneda.simbolo2 moneda,
		fin_movimiento_encabezado.referencia,
		fin_movimiento_encabezado.fecha::date + '12 hours'::interval fecha_movimiento,
		doc_tipo.numero_certificado,
		fin_movimiento_encabezado.id_cliente,
		fin_movimiento_encabezado.tc tipocambio,
		fin_banco.rfc banco_rfc,
		fin_banco.descripcion banco_nombre,
		fin_banco.cuenta banco_cuenta,
		fin_banco_catalogo.rfc beneficiario_banco_rfc,
		fin_movimiento_encabezado.cuenta_destino beneficiario_cuenta,
		fin_movimiento_encabezado.cantidad * fin_movimiento_encabezado.tc cantidad,
		doc_cobro_sat.codigo forma_pago,
		doc_venta_encabezado.id_cliente_domicilio cliente_domicilio,
		--fin_movimiento_encabezado.fecha_registro as fecha_actual,
		fin_movimiento_estatus.fecha - '1 hour'::interval fecha_actual,
		conf_sucursal_domicilio.cp as lugar_expedicion
	from fin_movimiento_encabezado
		inner join doc_tipo on doc_tipo.id = fin_movimiento_encabezado.id_doc_tipo
		inner join fin_banco on fin_banco.id = fin_movimiento_encabezado.id_fin_banco
		inner join fin_moneda on fin_moneda.id = fin_banco.id_fin_moneda
		inner join fin_movimiento_venta_referencia on fin_movimiento_venta_referencia.id_fin_movimiento_encabezado = fin_movimiento_encabezado.id
		inner join doc_venta_encabezado on doc_venta_encabezado.id = fin_movimiento_venta_referencia.id_doc_venta_encabezado
		inner join doc_cobro on doc_cobro.id = fin_movimiento_encabezado.id_doc_cobro
		inner join doc_cobro_sat on doc_cobro_sat.id = doc_cobro.id_doc_cobro_sat
		left join fin_banco_catalogo on fin_banco_catalogo.id = fin_movimiento_encabezado.id_fin_banco_catalogo
		inner join conf_sucursal on conf_sucursal.id = doc_tipo.id_conf_sucursal
		inner join conf_sucursal_domicilio on conf_sucursal_domicilio.id_conf_sucursal = conf_sucursal.id
		inner join fin_movimiento_estatus
		    on fin_movimiento_estatus.id_fin_movimiento_encabezado = fin_movimiento_encabezado.id
		    and fin_movimiento_estatus.id_doc_estatus = fin_movimiento_encabezado.id_doc_estatus
		    and fin_movimiento_estatus.id_doc_estatus = 19
	where
		fin_movimiento_encabezado.id = _id_fin_movimiento_encabezado
	into Registro;
	--==================================================================================================================
	-- Validamos que tengamos documentos relacionados dentro del movimiento financiero
	--==================================================================================================================
	if( (select count(id) from fin_movimiento_venta_referencia where id_fin_movimiento_encabezado = _id_fin_movimiento_encabezado) <= 0 ) then
		raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">' ||
				'Este documento no tiene documentos relacionados' ||
				'<br><font color=#8B0000><b>Posibles soluciones:</b></font><br/>1. Cancelar este movimiento.' ||
				 '<br/> 2. Asegurar haber selecionado los documentos de venta para el siguiente movimiento.' ||
				'</span>';
		return false;
	end if;
	--==================================================================================================================
	-- Validamos la longitud de NumOperacion <= 100
	--==================================================================================================================
	if( length(Registro.referencia) > 100 ) then
		raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">' ||
				'La cantidad de caracteres en Referencia supera el limite de 100' ||
				'<br><font color=#8B0000><b>Posibles soluciones:</b></font> Ajusta la referencia.' ||
				'</span>';
		return false;
	end if;
	if( Registro.tipocambio = 0 ) then
		raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">' ||
				'El tipo de cambio NO puede ser cero' ||
				'<br><font color=#8B0000><b>Posibles soluciones:</b></font> Ajusta la tipo de cambio, ir al menu opciones, guardar cambios.' ||
				'</span>';
		return false;
	end if;
	--==================================================================================================================
	-- Validacion de numeros de Cuenta Ordenante
	--==================================================================================================================
		case
			when Registro.forma_pago = '01' then
				if ( length(Registro.beneficiario_cuenta) > 0 ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
							'Cuando la Forma de Pago es <b>"[01] Efectivo"</b> no es necesaria la Cuenta Origen' ||
							'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, se debe dejar en blanco. <br> 2.- Si el campo ya esta vacio y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '02'  then
				if ( length(Registro.beneficiario_cuenta) not in(11, 18) and coalesce(Registro.beneficiario_banco_rfc,'') <>'' ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
							'Cuando la Forma de Pago es <b>"[02] Cheque nominativo"</b> La cuenta de Origen debe tener 11 o 18 Digitos' ||
							'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, pero no cumple con la cantidad de Digitos necesarios. <br> 2.- Si el campo ya esta correcto y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '03' then
				if ( length(Registro.beneficiario_cuenta) not in(10, 11, 16, 18) and coalesce(Registro.beneficiario_banco_rfc,'') <>'') then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
							'Cuando la Forma de Pago es <b>"[03] Transferencia electrónica de fondos"</b> La cuenta de Origen debe tener 10, 16 o 18 Digitos' ||
							'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, pero no cumple con la cantidad de Digitos necesarios. <br> 2.- Si el campo ya esta correcto y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '04'   then
				if ( length(Registro.beneficiario_cuenta) not in(16) and coalesce(Registro.beneficiario_banco_rfc,'') <>'' ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
							'Cuando la Forma de Pago es <b>"[04] Tarjeta de crédito"</b> La cuenta de Origen debe tener 11, 16 o 18 Digitos' ||
							'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, pero no cumple con la cantidad de Digitos necesarios. <br> 2.- Si el campo ya esta correcto y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '05'  then
				if ( length(Registro.beneficiario_cuenta) not in(10,11,15,16,18) and coalesce(Registro.beneficiario_banco_rfc,'') <>'' ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
							'Cuando la Forma de Pago es <b>"[05] Monedero electrónico"</b> La cuenta de Origen debe tener 11, 16 o 18 Digitos' ||
							'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, pero no cumple con la cantidad de Digitos necesarios. <br> 2.- Si el campo ya esta correcto y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '06'  then
				if ( length(Registro.beneficiario_cuenta) not in(10) and coalesce(Registro.beneficiario_banco_rfc,'') <>'') then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
							'Cuando la Forma de Pago es <b>"[06] Dinero electrónico"</b> La cuenta de Origen debe tener 11, 16 o 18 Digitos' ||
							'La cuenta de Origen debe tener 11, 16 o 18 Digitos' ||
							'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, pero no cumple con la cantidad de Digitos necesarios. <br> 2.- Si el campo ya esta correcto y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '08' then
				if ( length(Registro.beneficiario_cuenta) > 0 ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
							'Cuando la Forma de Pago es <b>"[08] Vales de despensa"</b> no es necesaria la Cuenta Origen' ||
							'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, se debe dejar en blanco. <br> 2.- Si el campo ya esta vacio y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '12' then
				if ( length(Registro.beneficiario_cuenta) > 0 ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
					'Cuando la Forma de Pago es <b>"[12] Dación en pago"</b> no es necesaria la Cuenta Origen' ||
					'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, se debe dejar en blanco. <br> 2.- Si el campo ya esta vacio y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '13' then
				if ( length(Registro.beneficiario_cuenta) > 0 ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
					'Cuando la Forma de Pago es <b>"[13] Pago por subrogación"</b> no es necesaria la Cuenta Origen' ||
					'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, se debe dejar en blanco. <br> 2.- Si el campo ya esta vacio y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '14' then
				if ( length(Registro.beneficiario_cuenta) > 0 ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
					'Cuando la Forma de Pago es <b>"[14] Pago por consignación"</b> no es necesaria la Cuenta Origen' ||
					'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, se debe dejar en blanco. <br> 2.- Si el campo ya esta vacio y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '15' then
				if ( length(Registro.beneficiario_cuenta) > 0 ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
					'Cuando la Forma de Pago es <b>"[15] Condonación"</b> no es necesaria la Cuenta Origen' ||
					'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, se debe dejar en blanco. <br> 2.- Si el campo ya esta vacio y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '17' then
				if ( length(Registro.beneficiario_cuenta) > 0 ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
					'Cuando la Forma de Pago es <b>"[17] Compensación"</b> no es necesaria la Cuenta Origen' ||
					'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, se debe dejar en blanco. <br> 2.- Si el campo ya esta vacio y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '23' then
				if ( length(Registro.beneficiario_cuenta) > 0 ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
					'Cuando la Forma de Pago es <b>"[23] Novación"</b> no es necesaria la Cuenta Origen' ||
					'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, se debe dejar en blanco. <br> 2.- Si el campo ya esta vacio y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '24' then
				if ( length(Registro.beneficiario_cuenta) > 0 ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
					'Cuando la Forma de Pago es <b>"[24] Confusión"</b> no es necesaria la Cuenta Origen' ||
					'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, se debe dejar en blanco. <br> 2.- Si el campo ya esta vacio y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '25' then
				if ( length(Registro.beneficiario_cuenta) > 0 ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
					'Cuando la Forma de Pago es <b>"[25] Remisión de deuda"</b> no es necesaria la Cuenta Origen' ||
					'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, se debe dejar en blanco. <br> 2.- Si el campo ya esta vacio y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '26' then
				if ( length(Registro.beneficiario_cuenta) > 0 ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
					'Cuando la Forma de Pago es <b>"[26] Prescripción o caducidad"</b> no es necesaria la Cuenta Origen' ||
					'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, se debe dejar en blanco. <br> 2.- Si el campo ya esta vacio y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '27' then
				if ( length(Registro.beneficiario_cuenta) > 0 ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
					'Cuando la Forma de Pago es <b>"[27] A satisfacción del acreedor"</b> no es necesaria la Cuenta Origen' ||
					'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, se debe dejar en blanco. <br> 2.- Si el campo ya esta vacio y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '28' then
				if ( length(Registro.beneficiario_cuenta) not in(16) and coalesce(Registro.beneficiario_banco_rfc,'') <>'') then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
							'Cuando la Forma de Pago es <b>"[28] Tarjeta de débito"</b> La cuenta de Origen debe tener 16 Digitos' ||
							'<br><font color=#8B0000><b>Posibles causas:</b></font> Deberas corregir.' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '29' then
				if ( length(Registro.beneficiario_cuenta) not in(15,16) and coalesce(Registro.beneficiario_banco_rfc,'') <>'') then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
							'Cuando la Forma de Pago es <b>"[29] Tarjeta de servicios"</b> La cuenta de Origen debe tener 15 o 16 Digitos' ||
							'<br><font color=#8B0000><b>Posibles causas:</b></font> Deberas corregir.' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '30' then
				if ( length(Registro.beneficiario_cuenta) > 0 ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
					'Cuando la Forma de Pago es <b>"[30] Aplicación de anticipos"</b> no es necesaria la Cuenta Origen' ||
					'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, se debe dejar en blanco. <br> 2.- Si el campo ya esta vacio y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '31' then
				if ( length(Registro.beneficiario_cuenta) > 0 ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
					'Cuando la Forma de Pago es <b>"[31] Intermediario pagos"</b> no es necesaria la Cuenta Origen' ||
					'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, se debe dejar en blanco. <br> 2.- Si el campo ya esta vacio y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			when Registro.forma_pago = '99' then
				if ( length(Registro.beneficiario_cuenta) > 0 ) then
					raise exception SQLSTATE 'E0002' using
						message = '<span style="font-size:12px">' ||
							'Cuando la Forma de Pago es <b>"[99] Por definir"</b> no es necesaria la Cuenta Origen' ||
							'<br><font color=#8B0000><b>Posibles causas:</b></font> <br>1.- El campo <b>"Cuenta Origen"</b> tiene información, se debe dejar en blanco. <br> 2.- Si el campo ya esta vacio y sigue saliendo este mensaje, ve al menu <b>"Opciones" -> "Guardar Cambios"</b>. ' ||
							'</span>';
					return false;
				end if;
			else
				raise exception SQLSTATE 'E0002' using
					message = '<span style="font-size:12px">' ||
						'No hay forma de Pago' ||
						'<br><font color=#8B0000><b>Posibles causas:</b></font>Asignar Forma de Pago</b>. ' ||
						'</span>';
				return false;
		end case;
	--==================================================================================================================
	-- Emisor
	--==================================================================================================================
	_Emisor := (
		select
			xmlelement(name "cfdi:Emisor",
				xmlattributes(
					conf_empresa.rfc as "Rfc",
					conf_empresa.nombre as "Nombre",
					sat_regimenfiscal.codigo as "RegimenFiscal"
				),
				null
			)
		from conf_empresa
			inner join sat_regimenfiscal on sat_regimenfiscal.id = conf_empresa.id_sat_regimenfiscal
		where conf_empresa.id = 1
	);
	--==================================================================================================================
	-- Receptor
	--==================================================================================================================
	_Receptor := (
		select
			xmlelement(name "cfdi:Receptor",
				xmlattributes(
					rfc as "Rfc",
					case when rfc ilike 'XEXX010101000' or rfc ilike 'XEXX010101000' then
					        Registro.lugar_expedicion
					    else
					        cliente_domicilio.cp
					end as "DomicilioFiscalReceptor",
					trim((cliente.nombre || ' ' || cliente.paterno || ' ' || cliente.materno)) as "Nombre",
					sat_regimenfiscal.codigo as "RegimenFiscalReceptor",
					case when rfc ilike 'XEXX010101000' then pais.c_pais end as "ResidenciaFiscal",
					case when rfc ilike 'XEXX010101000' then cliente.id_fiscal end as "NumRegIdTrib",
					'CP01' as "UsoCFDI"
				),
				null
			)
		from cliente
			inner join cliente_domicilio on cliente_domicilio.id_cliente = cliente.id and cliente_domicilio.id = Registro.cliente_domicilio
			inner join municipio on municipio.id = cliente_domicilio.id_municipio
			inner join estado on estado.id = municipio.id_estado
			inner join pais on pais.id = estado.id_pais
			inner join sat_regimenfiscal on  sat_regimenfiscal.id = cliente.id_sat_regimenfiscal
		where
			cliente.id = Registro.id_cliente
	);
	if _Receptor is null then
	    raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">' ||
				'Poblemas con datos del Receptor' ||
				'<br><font color=#8B0000><b>Posibles causas:</b></font> Informacion Incompleta del Cliente.' ||
				'</span>';
	end if;
	--==================================================================================================================
	-- Generamos los UUID relacionados
	--==================================================================================================================
	_Relacionados := (
		select
			xmlelement(
				name "cfdi:CfdiRelacionados",
				xmlattributes(
					relaciones.codigo as "TipoRelacion"
				),
				xmlagg(
					xmlelement(
						name "cfdi:CfdiRelacionado",
						xmlattributes(
							(relaciones.uuid) as "UUID"
						),
					null
					)
				)
			)
		from (
			select
				sat_tipo_relacion.codigo,
				fin_movimiento_recepcion_pago.uuid
			from fin_movimiento_encabezado_relacion
				inner join fin_movimiento_encabezado on fin_movimiento_encabezado.id = fin_movimiento_encabezado_relacion.id_fin_movimiento_origen
				inner join doc_tipo on doc_tipo.id = fin_movimiento_encabezado.id_doc_tipo
				inner join sat_tipo_relacion on sat_tipo_relacion.id = fin_movimiento_encabezado_relacion.id_sat_tipo_relacion
				left join fin_movimiento_recepcion_pago on fin_movimiento_recepcion_pago.id_fin_movimiento_encabezado = fin_movimiento_encabezado.id
			where
				fin_movimiento_encabezado_relacion.id_fin_movimiento_encabezado = _id_fin_movimiento_encabezado
			order by
				fin_movimiento_encabezado_relacion.id
		) relaciones GROUP BY codigo
	);
	--==================================================================================================================
	-- Conceptos
	--==================================================================================================================
	_Conceptos := (
		select
			xmlagg(xmlelement(name "cfdi:Concepto",
				xmlattributes(
					'84111506' as "ClaveProdServ",
					1 as "Cantidad",
					'ACT' as "ClaveUnidad",
					'Pago' as "Descripcion",
					0 as "ValorUnitario",
					0 as "Importe",
					'01' as "ObjetoImp"
				),
				null
			))
	);
	--==================================================================================================================
	-- Documentos
	--==================================================================================================================
	_Documentos :=(
		select
			xmlagg(
				xmlelement(
					name "pago20:DoctoRelacionado",
					xmlattributes(
						--==============================================================================================
						-- Se debe registrar el identificador del documento relacionado con el pago. Este dato debe
						-- ser un folio fiscal de Factura Electrónica.
						--==============================================================================================
						doc_venta_encabezado_sat.uuid as "IdDocumento",
						--==============================================================================================
						-- Se puede registrar la serie del comprobante para control interno del contribuyente,
						-- acepta una cadena de caracteres desde 1 hasta 25.
						--==============================================================================================
						case when prefijo = '' then null else prefijo end as "Serie",
						--==============================================================================================
						-- Se puede registrar el folio del comprobante para control interno del contribuyente, acepta
						-- una cadena de caracteres desde 1 hasta 40.
						--==============================================================================================
						doc_venta_encabezado.folio as "Folio",
						--==============================================================================================
						-- Se debe registrar la clave de la moneda utilizada en los importes del documento
						-- relacionado, cuando se usa moneda nacional o el documento relacionado no especifica la
						-- moneda se registra MXN (Peso Mexicano).
						-- Los importes registrados en los campos ImpSaldoAnt, ImpPagado e ImpSaldoInsoluto de
						-- esta sección, deben corresponder a esta moneda.
						--==============================================================================================
						simbolo2 as "MonedaDR",
						--==============================================================================================
						-- Es el tipo de cambio conforme con la moneda registrada en el documento relacionado.
						-- Este dato es requerido cuando la moneda del documento relacionado es distinta de la
						-- moneda de pago.
						--==============================================================================================
						case
							when
								fin_movimiento_encabezado.tc > 1.00
								and doc_venta_encabezado.id_fin_moneda <> fin_banco.id_fin_moneda
							then
								round(1.0 / fin_movimiento_encabezado.tc, 10)
							when
								fin_movimiento_encabezado.tc < 1.00
								and doc_venta_encabezado.id_fin_moneda <> fin_banco.id_fin_moneda
							then
								round(1.00 / fin_movimiento_encabezado.tc,10)
							when
								fin_movimiento_encabezado.tc = 1.00
								and doc_venta_encabezado.id_fin_moneda <> fin_banco.id_fin_moneda
							then
								trunc(fin_movimiento_encabezado.tc, 10)
							when
								fin_movimiento_encabezado.tc > 1.00
								and doc_venta_encabezado.id_fin_moneda = fin_banco.id_fin_moneda
							then
								1
							when
								fin_movimiento_encabezado.tc < 1.00
								and doc_venta_encabezado.id_fin_moneda = fin_banco.id_fin_moneda
							then
								1
							when
								fin_movimiento_encabezado.tc = 1.00
								and doc_venta_encabezado.id_fin_moneda = fin_banco.id_fin_moneda
							then
								1
							else
								1
						end as "EquivalenciaDR",
						--==============================================================================================
						-- Se debe registrar el número de parcialidad que corresponde al pago.
						--==============================================================================================
						(
							select conteo
							from
							(select
								row_number() over (order by fin_movimiento_encabezado.id) conteo,
								fin_movimiento_encabezado.id
							from fin_movimiento_venta_referencia cobros
								inner join fin_movimiento_encabezado
									on fin_movimiento_encabezado.id = cobros.id_fin_movimiento_encabezado
									and fin_movimiento_encabezado.cantidad > 0
							where
								cobros.id_doc_venta_encabezado = venta_cobranza.id_doc_venta_encabezado
								and cobros.importe > 0
							) as datos
							where
							    datos.id = _id_fin_movimiento_encabezado
						) as "NumParcialidad",
						--==============================================================================================
						-- Se debe registrar el monto del saldo insoluto de la parcialidad anterior. En el caso de que
						-- sea la primer parcialidad este campo debe contener el importe total del documento
						-- relacionado.
						--==============================================================================================
						round(
							doc_venta_encabezado_saldo(doc_venta_encabezado.id, (Registro.fecha_movimiento::date - '1 day'::interval)::date, _id_fin_movimiento_encabezado)
							- coalesce(nota_credito.total, 0),
						2)  as "ImpSaldoAnt",
						--==============================================================================================
						-- Se debe registrar el importe pagado que corresponde al documento relacionado.
						--==============================================================================================
						round(venta_cobranza.importe - coalesce(nota_credito.total,0), 2)  as "ImpPagado",
						--==============================================================================================
						-- Se debe registrar la diferencia entre el importe del saldo anterior y el monto del pago
						--==============================================================================================
						round(
							doc_venta_encabezado_saldo(doc_venta_encabezado.id, (Registro.fecha_movimiento::date)::date, _id_fin_movimiento_encabezado)
						 	- (venta_cobranza.importe),
						2) as "ImpSaldoInsoluto",
						--==============================================================================================
						-- Se sebe registrar la clave correspondiente para indicar si el pago del documento
						-- relacionado es objeto o no de impuesto.
						-- 01	No objeto de impuesto.
						-- 02	Sí objeto de impuesto.
						-- 03	Sí objeto del impuesto y no obligado al desglose.
						--==============================================================================================
						'02' as "ObjetoImpDR"
						--==============================================================================================
					),
					xmlelement(
						name "pago20:ImpuestosDR",
						(
                            with datos as (
                                select
                                    trunc((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * sum(doc_venta_detalle.importe), 6) "BaseDR",
                                    trunc((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * sum(doc_venta_detalle_impuesto.importe), 6) "ImporteDR",
                                    doc_impuesto_tipo.codigo as "ImpuestoDR",
                                    trim(to_char(doc_impuesto.tasa / 100.0, '0.000000')) as "TasaOCuotaDR",
                                    doc_impuesto_factor.codigo as "TipoFactorDR"
                                from doc_venta_encabezado
                                    inner join doc_venta_detalle on doc_venta_detalle.id_doc_venta_encabezado = doc_venta_encabezado.id
                                    inner join doc_venta_detalle_impuesto on doc_venta_detalle_impuesto.id_doc_venta_detalle = doc_venta_detalle.id
                                    inner join doc_impuesto
                                        on doc_impuesto.id = doc_venta_detalle_impuesto.id_doc_impuesto
                                        and doc_impuesto.retencion = true
                                    inner join doc_impuesto_factor on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
                                    inner join doc_impuesto_tipo on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                                    inner join fin_movimiento_venta_referencia on fin_movimiento_venta_referencia.id_doc_venta_encabezado = doc_venta_encabezado.id
                                    inner join fin_movimiento_encabezado on fin_movimiento_encabezado.id = fin_movimiento_venta_referencia.id_fin_movimiento_encabezado
                                where
                                    doc_venta_encabezado.id = venta_cobranza.id_doc_venta_encabezado
                                group by
                                    doc_impuesto.id,
                                    doc_impuesto_tipo.id,
                                    doc_impuesto_factor.id,
                                    fin_movimiento_venta_referencia.id_doc_venta_encabezado,
                                    fin_movimiento_venta_referencia.importe,
                                    doc_venta_encabezado.id
                            )
                            select
                                xmlelement(
                                    name "pago20:RetencionesDR",
                                    xmlagg(
                                        xmlelement(
                                            name "pago20:RetencionDR",
                                            xmlattributes(
                                                "BaseDR",
                                                "ImporteDR",
                                                "ImpuestoDR",
                                                "TasaOCuotaDR",
                                                "TipoFactorDR"
                                            )
                                        )
                                    )
                                )
                            from datos
                        ),
						--==============================================================================================
						-- En este nodo se pueden expresar los impuestos trasladados aplicables conforme al monto
						-- del pago recibido.
						-- En este nodo se debe expresar la información detallada de un traslado de impuesto
						-- específico conforme al monto del pago recibido.
						-- En el caso de que un documento relacionado contenga impuesto trasladado por Tasa y
						-- Cuota, se debe expresar en diferentes apartados.
						--==============================================================================================
						(
                            with datos as (
                                select
                                    sum("BaseDR") - coalesce(nota_credito.importe, 0.0) as "BaseDR",
                                    sum("ImporteDR") - coalesce(nota_credito.impuesto, 0.0) as "ImporteDR",
                                    "ImpuestoDR",
                                    "TasaOCuotaDR",
                                    "TipoFactorDR"
                                from (
                                    select
                                        trunc((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * sum(doc_venta_detalle.importe), 6) "BaseDR",
                                        trunc((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * sum(doc_venta_detalle_impuesto.importe), 6) "ImporteDR",
                                        doc_impuesto_tipo.codigo as "ImpuestoDR",
                                        trim(to_char(doc_impuesto.tasa / 100.0, '0.000000')) as "TasaOCuotaDR",
                                        doc_impuesto_factor.codigo as "TipoFactorDR"
                                    from doc_venta_encabezado
                                        inner join doc_venta_detalle on doc_venta_detalle.id_doc_venta_encabezado = doc_venta_encabezado.id
                                        inner join doc_venta_detalle_impuesto on doc_venta_detalle_impuesto.id_doc_venta_detalle = doc_venta_detalle.id
                                        inner join doc_impuesto
                                            on doc_impuesto.id = doc_venta_detalle_impuesto.id_doc_impuesto
                                            and doc_impuesto.retencion = false
                                        inner join doc_impuesto_factor on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
                                        inner join doc_impuesto_tipo on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                                        inner join fin_movimiento_venta_referencia on fin_movimiento_venta_referencia.id_doc_venta_encabezado = doc_venta_encabezado.id
                                        inner join fin_movimiento_encabezado
                                            on fin_movimiento_encabezado.id = fin_movimiento_venta_referencia.id_fin_movimiento_encabezado
                                            and fin_movimiento_encabezado.id = _id_fin_movimiento_encabezado
                                    where
                                        doc_venta_encabezado.id = venta_cobranza.id_doc_venta_encabezado
                                    group by
                                        doc_impuesto.id,
                                        doc_impuesto_tipo.id,
                                        doc_impuesto_factor.id,
                                        fin_movimiento_venta_referencia.id_doc_venta_encabezado,
                                        fin_movimiento_venta_referencia.importe,
                                        doc_venta_encabezado.id
                                    ) sumas
                                group by
                                    "ImpuestoDR",
                                    "TasaOCuotaDR",
                                    "TipoFactorDR"
                            )
                            select
                                xmlelement(
                                    name "pago20:TrasladosDR",
                                    xmlagg(
                                        xmlelement(
                                            name "pago20:TrasladoDR",
                                            xmlattributes(
                                                "BaseDR",
                                                "ImporteDR",
                                                case when "TipoFactorDR" != 'Exento' then "ImpuestoDR" end as "ImpuestoDR",
                                                case when "TipoFactorDR" != 'Exento' then "TasaOCuotaDR" end as "TasaOCuotaDR",
                                                "TipoFactorDR"
                                            )
                                        )
                                    )
                                )
                            from datos
                        )
						--==============================================================================================
					),
				null
			)
			)
		from fin_movimiento_venta_referencia as venta_cobranza
			inner join doc_venta_encabezado on doc_venta_encabezado.id = venta_cobranza.id_doc_venta_encabezado
			inner join fin_moneda on fin_moneda.id = doc_venta_encabezado.id_fin_moneda
			inner join doc_venta_encabezado_extra on doc_venta_encabezado_extra.id_doc_venta_encabezado = doc_venta_encabezado.id
			inner join doc_venta_metodopago on doc_venta_metodopago.id = doc_venta_encabezado_extra.id_doc_venta_metodopago
			inner join doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo
			inner join doc_venta_encabezado_sat on doc_venta_encabezado_sat.id_doc_venta_encabezado = doc_venta_encabezado.id
			inner join fin_movimiento_encabezado ON venta_cobranza.id_fin_movimiento_encabezado = fin_movimiento_encabezado.id
			inner join fin_banco on fin_banco.id = fin_movimiento_encabezado.id_fin_banco
			left join (
				select
					fin_movimiento_venta_referencia.id_fin_movimiento_encabezado,
					doc_venta_encabezado_extra.id_doc_venta_encabezado id_nc,
					doc_venta_encabezado_extra_relacion.id_doc_venta_encabezado id_factura,
					sp_doc_venta_encabezado_select_subtotal(doc_venta_encabezado.id) importe,
					sp_doc_venta_encabezado_impuesto(doc_venta_encabezado.id) impuesto,
					doc_venta_encabezado_saldo(
						doc_venta_encabezado.id,
						(current_date::date - '1 day'::interval)::date,
						_id_fin_movimiento_encabezado
					) as total
				from doc_venta_encabezado
					inner join fin_movimiento_venta_referencia
					    on fin_movimiento_venta_referencia.id_doc_venta_encabezado = doc_venta_encabezado.id
					    and fin_movimiento_venta_referencia.id_fin_movimiento_encabezado = _id_fin_movimiento_encabezado
					inner join doc_venta_encabezado_extra on doc_venta_encabezado_extra.id_doc_venta_encabezado = doc_venta_encabezado.id
					inner join doc_venta_encabezado_extra_relacion on doc_venta_encabezado_extra_relacion.id_doc_venta_encabezado_extra = doc_venta_encabezado_extra.id
				where
					doc_venta_encabezado.id_doc_tipo = 8
					and doc_venta_encabezado.id_doc_estatus not in (12,3,15)
				) nota_credito
					on  nota_credito.id_factura = doc_venta_encabezado.id
					and nota_credito.id_nc not in (doc_venta_encabezado.id)
		where
			venta_cobranza.id_fin_movimiento_encabezado = _id_fin_movimiento_encabezado
			and venta_cobranza.importe > 0
	);
	_ImpuestosP := (
		xmlelement(
		    --==========================================================================================================
		    -- En este nodo se puede expresar el resumen de los impuestos aplicables conforme al
		    -- monto del pago recibido, expresados a la moneda de pago.
		    --==========================================================================================================
			name "pago20:ImpuestosP",
			(
				with data as(
					select
					    case
					        when fin_banco.id_fin_moneda = doc_venta_encabezado.id_fin_moneda then
					            -- Si las monedas son iguales la operacion continua
					            round(sum((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle.importe), 6)
					        when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 147 then
					            -- Si las monedas NO son iguales y el cobro es USD
					            round(sum((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle.importe), 6)
					            / fin_movimiento_encabezado.tc
					        when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 101 then
					        -- Si las monedas NO son iguales y el cobro es MXN
					            round(sum((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle.importe), 6)
					            * fin_movimiento_encabezado.tc
					    end "BaseP",
					    case
					        when fin_banco.id_fin_moneda = doc_venta_encabezado.id_fin_moneda then
					            -- Si las monedas son iguales la operacion continua
					            round(sum((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle_impuesto.importe), 6)
					        when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 147 then
					            -- Si las monedas NO son iguales y el cobro es USD
					            round(sum((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle_impuesto.importe), 6)
					            / fin_movimiento_encabezado.tc
					        when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 101 then
					        -- Si las monedas NO son iguales y el cobro es MXN
					            round(sum((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle_impuesto.importe), 6)
					            * fin_movimiento_encabezado.tc
					    end "ImporteP",
                        doc_impuesto_tipo.codigo as "ImpuestoP",
                        trim(to_char(doc_impuesto.tasa / 100.0, '0.000000')) as "TasaOCuotaP",
                        doc_impuesto_factor.codigo as "TipoFactorP",
                        doc_impuesto.retencion as "Retencion"
                    from doc_venta_encabezado
                        inner join doc_venta_detalle on doc_venta_detalle.id_doc_venta_encabezado = doc_venta_encabezado.id
                        inner join doc_venta_detalle_impuesto on doc_venta_detalle_impuesto.id_doc_venta_detalle = doc_venta_detalle.id
                        inner join doc_impuesto
                            on doc_impuesto.id = doc_venta_detalle_impuesto.id_doc_impuesto
                            and doc_impuesto.retencion = true
                        inner join doc_impuesto_factor on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
                        inner join doc_impuesto_tipo on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                        inner join fin_movimiento_venta_referencia on fin_movimiento_venta_referencia.id_doc_venta_encabezado = doc_venta_encabezado.id
                        inner join fin_movimiento_encabezado
                            on fin_movimiento_encabezado.id = fin_movimiento_venta_referencia.id_fin_movimiento_encabezado
                            and fin_movimiento_encabezado.id = _id_fin_movimiento_encabezado
                        inner join fin_banco on fin_banco.id = fin_movimiento_encabezado.id_fin_banco
                    group by
                        doc_impuesto.id,
                        doc_impuesto_tipo.id,
                        doc_impuesto_factor.id,
                        fin_movimiento_encabezado.id,
                        fin_banco.id_fin_moneda,
                        doc_venta_encabezado.id_fin_moneda
				)
				select
				case when  data."Retencion"  = true then
					xmlelement(
						name "pago20:RetencionesP",
						xmlagg(
							xmlelement(
								name "pago20:RetencionP",
								xmlattributes(
								    round("ImporteP", 6) as "ImporteP",
									"ImpuestoP"
								)
							)
						)
					) end
				from data
				group by data."Retencion"
			),
			(
				with data as(
				    select
				        sum("BaseP") "BaseP",
				        sum("ImporteP") "ImporteP",
				        "ImpuestoP",
                        "TasaOCuotaP",
                        "TipoFactorP",
                        "Retencion"
				    from (
                        select
                            round(sum(
                                case
                                    when fin_banco.id_fin_moneda = doc_venta_encabezado.id_fin_moneda then
                                        -- Si las monedas son iguales la operacion continua
                                        (fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle.importe
                                    when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 147 then
                                        -- Si las monedas NO son iguales y el cobro es USD
                                        -- MXN => USD
                                        (fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle.importe
                                        / fin_movimiento_encabezado.tc
                                    when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 101 then
                                        -- Si las monedas NO son iguales y el cobro es MXN
                                        -- USD => MXN
                                        (fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle.importe
                                        / round(1.0 / fin_movimiento_encabezado.tc, 10)
                                end),
                            6) "BaseP",
                            round(sum(
                                case
                                    when fin_banco.id_fin_moneda = doc_venta_encabezado.id_fin_moneda then
                                        -- Si las monedas son iguales la operacion continua
                                        (fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle_impuesto.importe
                                    when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 147 then
                                        -- Si las monedas NO son iguales y el cobro es USD
                                        (fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle_impuesto.importe
                                        / fin_movimiento_encabezado.tc
                                    when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 101 then
                                    -- Si las monedas NO son iguales y el cobro es MXN
                                        (fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle_impuesto.importe
                                        / round(1.0 / fin_movimiento_encabezado.tc, 10)
                                end),
                            6) "ImporteP",
                            doc_impuesto_tipo.codigo as "ImpuestoP",
                            trim(to_char(doc_impuesto.tasa / 100.0, '0.000000')) as "TasaOCuotaP",
                            doc_impuesto_factor.codigo as "TipoFactorP",
                            doc_impuesto.retencion as "Retencion"
                        from doc_venta_encabezado
                            inner join doc_venta_detalle on doc_venta_detalle.id_doc_venta_encabezado = doc_venta_encabezado.id
                            inner join doc_venta_detalle_impuesto on doc_venta_detalle_impuesto.id_doc_venta_detalle = doc_venta_detalle.id
                            inner join doc_impuesto
                                on doc_impuesto.id = doc_venta_detalle_impuesto.id_doc_impuesto
                                and doc_impuesto.retencion = false
                            inner join doc_impuesto_factor on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
                            inner join doc_impuesto_tipo on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                            inner join fin_movimiento_venta_referencia on fin_movimiento_venta_referencia.id_doc_venta_encabezado = doc_venta_encabezado.id
                            inner join fin_movimiento_encabezado
                                on fin_movimiento_encabezado.id = fin_movimiento_venta_referencia.id_fin_movimiento_encabezado
                                and fin_movimiento_encabezado.id = _id_fin_movimiento_encabezado
                            inner join fin_banco on fin_banco.id = fin_movimiento_encabezado.id_fin_banco
                        group by
                            doc_impuesto.id,
                            doc_impuesto_tipo.id,
                            doc_impuesto_factor.id,
                            fin_movimiento_encabezado.id,
                            fin_banco.id_fin_moneda,
                            fin_movimiento_venta_referencia.id,
                            doc_venta_encabezado.id
                    ) as detalles
                    group by
                        "ImpuestoP",
                        "TasaOCuotaP",
                        "TipoFactorP",
                        "Retencion"
				)
				select
				    case when data."Retencion" = false then
                        xmlelement(
                            name "pago20:TrasladosP",
                            xmlagg(
                                xmlelement(
                                    name "pago20:TrasladoP",
                                    xmlattributes(
                                        "BaseP" as "BaseP",
                                        "ImporteP" as "ImporteP",
                                        "ImpuestoP",
                                        "TasaOCuotaP",
                                        "TipoFactorP"
                                    )
                                )
                            )
					    )
					end
				from data
				group by
				    data."Retencion"
			)
		)
	);
	--==================================================================================================================
    -- Nodo requerido para especificar el monto total de los pagos y el total de los impuestos,
    -- deben ser expresados en MXN
    --==================================================================================================================
    with totales as(
        select
            --==========================================================================================================
            -- TotalRetencionesIVA
            --Se puede registrar el total de los impuestos retenidos de IVA que se desprenden de los pagos
            --==========================================================================================================
            (
                select
                    sum(tempo."ImporteP"::numeric) as base
                from (
                    select
                        trim(to_char(round(sum(fin_movimiento_venta_referencia_impuesto.importe), 2), '999999999.00')) as "ImporteP"
                    from fin_movimiento_venta_referencia
                        inner join  fin_movimiento_venta_referencia_impuesto on fin_movimiento_venta_referencia_impuesto.id_fin_movimiento_venta_referencia = fin_movimiento_venta_referencia.id
                        inner join doc_impuesto
                            on doc_impuesto.id = fin_movimiento_venta_referencia_impuesto.id_doc_impuesto
                            and doc_impuesto.retencion = true
                        inner join doc_impuesto_factor
                            on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
                            and doc_impuesto_factor.codigo = 'Tasa'
                        inner join doc_impuesto_tipo
                            on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                            and doc_impuesto_tipo.codigo = '002'
                    where
                        fin_movimiento_venta_referencia.id_fin_movimiento_encabezado = _id_fin_movimiento_encabezado
                ) tempo
            )  as "TotalRetencionesIVA",
            --==========================================================================================================
            -- TotalRetencionesISR
            --Se puede registrar el total de los impuestos retenidos de ISR que se desprenden de los pagos
            --==========================================================================================================
            (
                select
                    sum(tempo."BaseP"::numeric) as base
                from (
                    select
                        trim(to_char(round(sum(fin_movimiento_venta_referencia_impuesto.importe), 2), '999999999.00')) as "BaseP"
                    from fin_movimiento_venta_referencia
                        inner join  fin_movimiento_venta_referencia_impuesto on fin_movimiento_venta_referencia_impuesto.id_fin_movimiento_venta_referencia = fin_movimiento_venta_referencia.id
                        inner join doc_impuesto
                            on doc_impuesto.id = fin_movimiento_venta_referencia_impuesto.id_doc_impuesto
                            and doc_impuesto.retencion = true
                        inner join doc_impuesto_factor
                            on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
                            and doc_impuesto_factor.codigo = 'Tasa'
                        inner join doc_impuesto_tipo
                            on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                            and doc_impuesto_tipo.codigo = '001'
                    where
                        fin_movimiento_venta_referencia.id_fin_movimiento_encabezado = _id_fin_movimiento_encabezado
                ) tempo
            ) as "TotalRetencionesISR",
            --==========================================================================================================
            -- TotalRetencionesIEPS
            --Se puede registrar el total de los impuestos retenidos de IEPS que se desprenden de los pagos
            --==========================================================================================================
            (
                select
                    sum(tempo."BaseP"::numeric) as base
                from (
                    select
                        trim(to_char(round(sum(fin_movimiento_venta_referencia_impuesto.importe / (doc_impuesto.tasa / 100.0)), 2), '999999999.00')) as "BaseP"
                    from fin_movimiento_venta_referencia
                        inner join  fin_movimiento_venta_referencia_impuesto on fin_movimiento_venta_referencia_impuesto.id_fin_movimiento_venta_referencia = fin_movimiento_venta_referencia.id
                        inner join doc_impuesto
                            on doc_impuesto.id = fin_movimiento_venta_referencia_impuesto.id_doc_impuesto
                            and doc_impuesto.retencion = true
                        inner join doc_impuesto_factor
                            on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
                            and doc_impuesto_factor.codigo = 'Tasa'
                        inner join doc_impuesto_tipo
                            on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                            and doc_impuesto_tipo.codigo = '003'
                    where
                        fin_movimiento_venta_referencia.id_fin_movimiento_encabezado = _id_fin_movimiento_encabezado
                ) tempo
            ) as "TotalRetencionesIEPS",
            --==========================================================================================================
            -- TotalTrasladosBaseIVA16
            -- Se puede registrar el total de la base de IVA trasladado a la tasa del 16% que se desprende
            -- de los pagos. No se permiten valores negativos.
            --==========================================================================================================
            (
                select
                    trim(to_char(
                        round(sum(
                            case
                                when fin_banco.id_fin_moneda = doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 147 then
                                    -- Si las monedas SI son iguales y el cobro es USD, se debe convertir a MXN
                                    -- USD => USD
                                    (fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle.importe
                                    * fin_movimiento_encabezado.tc
                                when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 147 then
                                    -- Si las monedas NO son iguales y el cobro es USD, se debe convertir a MXN
                                    -- MXN => USD
                                    (fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle.importe
                                    * 1.0
                                when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 101 then
                                    -- Si las monedas NO son iguales y el cobro es MXN
                                    -- USD => MXN
                                    (fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle.importe
                                    * fin_movimiento_encabezado.tc
                                when fin_banco.id_fin_moneda = doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 101 then
                                    -- Si las monedas NO son iguales y el cobro es MXN
                                    -- MXN => MXN
                                    (fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle.importe
                                    * 1.0
                            end),
                        2),
                        '9999999990.00')
                    ) "BaseP"
                from doc_venta_encabezado
                    inner join doc_venta_detalle on doc_venta_detalle.id_doc_venta_encabezado = doc_venta_encabezado.id
                    inner join doc_venta_detalle_impuesto on doc_venta_detalle_impuesto.id_doc_venta_detalle = doc_venta_detalle.id
                    inner join doc_impuesto
                        on doc_impuesto.id = doc_venta_detalle_impuesto.id_doc_impuesto
                        and doc_impuesto.retencion = false
                        and doc_impuesto.tasa = 16.00
                    inner join doc_impuesto_factor on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
                    inner join doc_impuesto_tipo on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                    inner join fin_movimiento_venta_referencia on fin_movimiento_venta_referencia.id_doc_venta_encabezado = doc_venta_encabezado.id
                    inner join fin_movimiento_encabezado
                        on fin_movimiento_encabezado.id = fin_movimiento_venta_referencia.id_fin_movimiento_encabezado
                        and fin_movimiento_encabezado.id = _id_fin_movimiento_encabezado
                    inner join fin_banco on fin_banco.id = fin_movimiento_encabezado.id_fin_banco
                group by
                    doc_impuesto.id,
                    doc_impuesto_tipo.id,
                    doc_impuesto_factor.id,
                    fin_movimiento_encabezado.id,
                    fin_banco.id_fin_moneda,
                    doc_venta_encabezado.id_fin_moneda
            ) as "TotalTrasladosBaseIVA16",
            --==========================================================================================================
            -- TotalTrasladosImpuestoIVA16
            -- Se puede registrar el total de los impuestos de IVA trasladado a la tasa del 16% que se
            -- desprende de los pagos. No se permiten valores negativos
            --==========================================================================================================
            (
                select
                    trim(to_char(
                        round(sum(
                            case
                                when fin_banco.id_fin_moneda = doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 147 then
                                    -- Si las monedas SI son iguales y el cobro es USD, se debe convertir a MXN
                                    -- USD => USD
                                    (fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle_impuesto.importe
                                    * fin_movimiento_encabezado.tc
                                when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 147 then
                                    -- Si las monedas NO son iguales y el cobro es USD, se debe convertir a MXN
                                    -- MXN => USD
                                    (fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle_impuesto.importe
                                    * 1.0
                                when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 101 then
                                    -- Si las monedas NO son iguales y el cobro es MXN
                                    -- USD => MXN
                                    (fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle_impuesto.importe
                                    * fin_movimiento_encabezado.tc
                                when fin_banco.id_fin_moneda = doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 101 then
                                    -- Si las monedas NO son iguales y el cobro es MXN
                                    -- MXN => MXN
                                    (fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle_impuesto.importe
                                    * 1.0
                            end),
                        2),
                        '9999999990.00')
                    ) "ImporteP"
                from doc_venta_encabezado
                    inner join doc_venta_detalle on doc_venta_detalle.id_doc_venta_encabezado = doc_venta_encabezado.id
                    inner join doc_venta_detalle_impuesto on doc_venta_detalle_impuesto.id_doc_venta_detalle = doc_venta_detalle.id
                    inner join doc_impuesto
                        on doc_impuesto.id = doc_venta_detalle_impuesto.id_doc_impuesto
                        and doc_impuesto.retencion = false
                        and doc_impuesto.tasa = 16.00
                    inner join doc_impuesto_factor on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
                    inner join doc_impuesto_tipo on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                    inner join fin_movimiento_venta_referencia on fin_movimiento_venta_referencia.id_doc_venta_encabezado = doc_venta_encabezado.id
                    inner join fin_movimiento_encabezado
                        on fin_movimiento_encabezado.id = fin_movimiento_venta_referencia.id_fin_movimiento_encabezado
                        and fin_movimiento_encabezado.id = _id_fin_movimiento_encabezado
                    inner join fin_banco on fin_banco.id = fin_movimiento_encabezado.id_fin_banco
                group by
                    doc_impuesto.id,
                    doc_impuesto_tipo.id,
                    doc_impuesto_factor.id,
                    fin_movimiento_encabezado.id,
                    fin_banco.id_fin_moneda,
                    doc_venta_encabezado.id_fin_moneda
            ) as "TotalTrasladosImpuestoIVA16",
            --==========================================================================================================
            -- TotalTrasladosBaseIVA8
            -- Se puede registrar el total de la base de IVA trasladado a la tasa del 8% que se desprende
            -- de los pagos. No se permiten valores negativos
            --==========================================================================================================
            (
                select
                    trim(to_char(round(sum(fin_movimiento_venta_referencia_impuesto.importe / (doc_impuesto.tasa / 100.0) / (1.0 / doc_venta_encabezado.tc_general)), 2), '999999999.00')) as "BaseP"
                from fin_movimiento_venta_referencia
                    inner join fin_movimiento_venta_referencia_impuesto on fin_movimiento_venta_referencia_impuesto.id_fin_movimiento_venta_referencia = fin_movimiento_venta_referencia.id
                    inner join doc_venta_encabezado on doc_venta_encabezado.id = fin_movimiento_venta_referencia.id_doc_venta_encabezado
                    inner join doc_impuesto
                        on doc_impuesto.id = fin_movimiento_venta_referencia_impuesto.id_doc_impuesto
                        and doc_impuesto.retencion = false
                        and doc_impuesto.tasa = 8.00
                    inner join doc_impuesto_factor
                        on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
                        and doc_impuesto_factor.codigo = 'Tasa'
                    inner join doc_impuesto_tipo
                        on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                        and doc_impuesto_tipo.codigo = '002'
                where
                    fin_movimiento_venta_referencia.id_fin_movimiento_encabezado = _id_fin_movimiento_encabezado
            ) as "TotalTrasladosBaseIVA8",
            --==========================================================================================================
            -- TotalTrasladosImpuestoIVA8
            -- Se puede registrar el total de los impuestos de IVA trasladado a la tasa del 8% que se
            -- desprende de los pagos. No se permiten valores negativos.
            --==========================================================================================================
            (
                select
                    sum(tempo."ImporteP"::numeric) as base
                from (
                    select
                        trim(to_char(round(sum(fin_movimiento_venta_referencia_impuesto.importe), 2), '999999999.00')) as "ImporteP"
                    from fin_movimiento_venta_referencia
                        inner join  fin_movimiento_venta_referencia_impuesto on fin_movimiento_venta_referencia_impuesto.id_fin_movimiento_venta_referencia = fin_movimiento_venta_referencia.id
                        inner join doc_impuesto
                            on doc_impuesto.id = fin_movimiento_venta_referencia_impuesto.id_doc_impuesto
                            and doc_impuesto.retencion = false
                            and doc_impuesto.tasa = 8.00
                        inner join doc_impuesto_factor
                            on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
                            and doc_impuesto_factor.codigo = 'Tasa'
                        inner join doc_impuesto_tipo
                            on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                            and doc_impuesto_tipo.codigo = '002'
                    where
                        fin_movimiento_venta_referencia.id_fin_movimiento_encabezado = _id_fin_movimiento_encabezado
                ) tempo
            ) as "TotalTrasladosImpuestoIVA8",
            --==========================================================================================================
            -- TotalTrasladosBaseIVA0
            -- Se puede registrar el total de la base de IVA trasladado a la tasa del 0% que se desprende
            -- de los pagos. No se permiten valores negativos.
            --==========================================================================================================
            (
                select
                    sum(tempo."BaseP"::numeric) as base
                from (
                    select
                        trim(to_char(round(sum(fin_movimiento_venta_referencia.importe * fin_movimiento_encabezado.tc), 2), '999999990.00')) as "BaseP"
                    from fin_movimiento_venta_referencia
                        inner join fin_movimiento_encabezado on fin_movimiento_encabezado.id = fin_movimiento_venta_referencia.id_fin_movimiento_encabezado
                        inner join fin_movimiento_venta_referencia_impuesto on fin_movimiento_venta_referencia_impuesto.id_fin_movimiento_venta_referencia = fin_movimiento_venta_referencia.id
                        inner join doc_impuesto
                            on doc_impuesto.id = fin_movimiento_venta_referencia_impuesto.id_doc_impuesto
                            and doc_impuesto.retencion = false
                            and doc_impuesto.tasa = 0.00
                        inner join doc_impuesto_factor
                            on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
                            and doc_impuesto_factor.codigo = 'Tasa'
                        inner join doc_impuesto_tipo
                            on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                            and doc_impuesto_tipo.codigo = '002'
                    where
                        fin_movimiento_venta_referencia.id_fin_movimiento_encabezado = _id_fin_movimiento_encabezado
                ) tempo
            ) as "TotalTrasladosBaseIVA0",
            --==========================================================================================================
            -- TotalTrasladosImpuestoIVA0
            -- Se puede registrar el total de los impuestos de IVA trasladado a la tasa del 0% que se
            -- desprende de los pagos. No se permiten valores negativos.
            --==========================================================================================================
            (
                select
                    sum(tempo."ImporteP"::numeric) as base
                from (
                    select
                        trim(to_char(round(sum(fin_movimiento_venta_referencia_impuesto.importe), 2), '999999999.00')) as "ImporteP"
                    from fin_movimiento_venta_referencia
                        inner join  fin_movimiento_venta_referencia_impuesto on fin_movimiento_venta_referencia_impuesto.id_fin_movimiento_venta_referencia = fin_movimiento_venta_referencia.id
                        inner join doc_impuesto
                            on doc_impuesto.id = fin_movimiento_venta_referencia_impuesto.id_doc_impuesto
                            and doc_impuesto.retencion = false
                            and doc_impuesto.tasa = 0.00
                        inner join doc_impuesto_factor
                            on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
                            and doc_impuesto_factor.codigo = 'Tasa'
                        inner join doc_impuesto_tipo
                            on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                            and doc_impuesto_tipo.codigo = '002'
                    where
                        fin_movimiento_venta_referencia.id_fin_movimiento_encabezado = _id_fin_movimiento_encabezado
                ) tempo
            ) as "TotalTrasladosImpuestoIVA0",
            --==========================================================================================================
            -- TotalTrasladosBaseIVAExento
            -- Se puede registrar el total de la base de IVA trasladado exento que se desprende de los
            -- pagos. No se permiten valores negativos.
            --==========================================================================================================
            (
                select
                    sum(tempo."BaseP"::numeric) as base
                from (
                    select
                        trim(to_char(round(sum(fin_movimiento_venta_referencia_impuesto.importe), 2), '999999999.00')) as "BaseP"
                    from fin_movimiento_venta_referencia
                        inner join fin_movimiento_venta_referencia_impuesto on fin_movimiento_venta_referencia_impuesto.id_fin_movimiento_venta_referencia = fin_movimiento_venta_referencia.id
                        inner join doc_impuesto
                            on doc_impuesto.id = fin_movimiento_venta_referencia_impuesto.id_doc_impuesto
                            and doc_impuesto.retencion = false
                            and doc_impuesto.tasa = 0.00
                        inner join doc_impuesto_factor
                            on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
                            and doc_impuesto_factor.codigo = 'Exento'
                        inner join doc_impuesto_tipo
                            on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                            and doc_impuesto_tipo.codigo = '002'
                    where
                        fin_movimiento_venta_referencia.id_fin_movimiento_encabezado = _id_fin_movimiento_encabezado
                ) tempo
            ) as "TotalTrasladosBaseIVAExento",
            (
                select
                    trim(to_char(
                        case
                            when fin_banco.id_fin_moneda = doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 147 then
                                -- Si las monedas SI son iguales y el cobro es USD, se debe convertir a MXN
                                -- USD => USD
                                sum(fin_movimiento_venta_referencia.importe * fin_movimiento_encabezado.tc)
--                                 (round(sum((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle.importe), 2)
--                                 + round(sum((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle_impuesto.importe), 2)
--                                 ) * fin_movimiento_encabezado.tc
                            when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 147 then
                                -- Si las monedas NO son iguales y el cobro es USD, se debe convertir a MXN
                                -- MXN => USD
                                sum(fin_movimiento_venta_referencia.importe * 1.0)
--                                 (round(sum((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle.importe), 2)
--                                 + round(sum((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle_impuesto.importe), 2)
--                                 ) * 1.0
                            when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 101 then
                                -- Si las monedas NO son iguales y el cobro es MXN
                                -- USD => MXN
                                sum(fin_movimiento_venta_referencia.importe * fin_movimiento_encabezado.tc)
--                                 (round(sum((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle.importe), 2)
--                                 + round(sum((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle_impuesto.importe), 2)
--                                 ) * fin_movimiento_encabezado.tc
                            when fin_banco.id_fin_moneda = doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 101 then
                                -- Si las monedas NO son iguales y el cobro es MXN
                                -- MXN => MXN
                                sum(fin_movimiento_venta_referencia.importe * 1.0)
                                -- (round(sum((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle.importe), 2)
                                -- + round(sum((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle_impuesto.importe), 2)
                                -- ) * 1.0
                                -- Aqui pasa que sumamos 2 o mas documento que a nivel total deben ir redondeados a 2 decimales
--                                 (
--                                     sum(round((fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle.importe
--                                     + (fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)) * doc_venta_detalle_impuesto.importe, 2))
--                                 ) * 1.0
                        end,
                        '9999999999.00')
                    ) "ImporteP"
                from doc_venta_encabezado
--                     inner join doc_venta_detalle on doc_venta_detalle.id_doc_venta_encabezado = doc_venta_encabezado.id
--                     inner join doc_venta_detalle_impuesto on doc_venta_detalle_impuesto.id_doc_venta_detalle = doc_venta_detalle.id
--                     inner join doc_impuesto
--                         on doc_impuesto.id = doc_venta_detalle_impuesto.id_doc_impuesto
--                         and doc_impuesto.retencion = false
--                     inner join doc_impuesto_factor on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
--                     inner join doc_impuesto_tipo on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                    inner join fin_movimiento_venta_referencia on fin_movimiento_venta_referencia.id_doc_venta_encabezado = doc_venta_encabezado.id
                    inner join fin_movimiento_encabezado
                        on fin_movimiento_encabezado.id = fin_movimiento_venta_referencia.id_fin_movimiento_encabezado
                        and fin_movimiento_encabezado.id = _id_fin_movimiento_encabezado
                    inner join fin_banco on fin_banco.id = fin_movimiento_encabezado.id_fin_banco
                group by
--                     doc_impuesto.id,
--                     doc_impuesto_tipo.id,
--                     doc_impuesto_factor.id,
                    fin_movimiento_encabezado.id,
                    fin_banco.id_fin_moneda,
                    doc_venta_encabezado.id_fin_moneda
            ) as "MontoTotalPagos"
    )
    select xmlelement(
        name "pago20:Totales",
        xmlattributes(
            "TotalRetencionesIVA",
            "TotalRetencionesISR",
            "TotalRetencionesIEPS",
            "TotalTrasladosBaseIVA16",
            "TotalTrasladosImpuestoIVA16",
            "TotalTrasladosBaseIVA8",
            "TotalTrasladosImpuestoIVA8",
            "TotalTrasladosBaseIVA0",
            "TotalTrasladosImpuestoIVA0",
            "TotalTrasladosBaseIVAExento",
            "MontoTotalPagos"
            --==========================================================================================================
            -- Determinamos el importe total del cobro
            --==========================================================================================================
--             coalesce("TotalTrasladosBaseIVA16", '0')::numeric
--             + coalesce("TotalTrasladosImpuestoIVA16", '0')::numeric
--             + coalesce("TotalTrasladosBaseIVA8", '0')::numeric
--             + coalesce("TotalTrasladosImpuestoIVA8", '0')::numeric
--             + coalesce("TotalTrasladosBaseIVA0", '0')::numeric
--             + coalesce("TotalTrasladosImpuestoIVA0", '0')::numeric
--             + coalesce("TotalTrasladosBaseIVAExento", '0')::numeric
--             - coalesce("TotalRetencionesIVA", '0')::numeric
--             - coalesce("TotalRetencionesISR", '0')::numeric
--             - coalesce("TotalRetencionesIEPS", '0')::numeric as "MontoTotalPagos"
        )
    )
    from totales
    into _Totales;
	--==================================================================================================================
	-- Complemento de Pagos
	-- Nombre: jose Angeles
	-- Fecha: 2024-12-16
	-- Observaciones: Se agrega subquery para determinar montos totales, sin considerar IEPS en impuestos
	--==================================================================================================================
	_ComplementoPagos := (
        with documentos as (
            select
                fin_movimiento_encabezado.id as id_fin_movimiento_encabezado,
                fin_movimiento_venta_referencia.id_doc_venta_encabezado,
                replace(to_char(fin_movimiento_encabezado.fecha::date + '12 hours'::interval, 'YYYY-MM-DD HH24:MI:SS'), ' ', 'T') as "FechaPago",
                fin_movimiento_encabezado.referencia,
                doc_tipo.numero_certificado,
                fin_banco.rfc banco_rfc,
                fin_banco.descripcion banco_nombre,
                fin_banco.cuenta banco_cuenta,
                fin_banco_catalogo.rfc beneficiario_banco_rfc,
                fin_movimiento_encabezado.cuenta_destino beneficiario_cuenta,
                doc_cobro_sat.codigo forma_pago,
                round(sum(doc_venta_detalle.cantidad * doc_venta_detalle.precio), 2) - round(sum((doc_venta_detalle.cantidad * doc_venta_detalle.precio) * (doc_venta_detalle.descuento/100.0)), 2) as "BaseDR",
                trunc(fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(fin_movimiento_venta_referencia.id_doc_venta_encabezado), 10) factor,
                doc_venta_encabezado_sat.uuid as "IdDocumento",
                doc_tipo.prefijo as "Serie",
                doc_venta_encabezado.folio as "Folio",
                fin_moneda.simbolo2 as "MonedaDR",
                fin_moneda_pago.simbolo2 as "MonedaP",
                '02' as "ObjetoImpDR",
                case
                    when
                        fin_movimiento_encabezado.tc > 1.00
                        and doc_venta_encabezado.id_fin_moneda <> fin_banco.id_fin_moneda
                    then
                        round(1.0 / fin_movimiento_encabezado.tc, 10)
                    when
                        fin_movimiento_encabezado.tc < 1.00
                        and doc_venta_encabezado.id_fin_moneda <> fin_banco.id_fin_moneda
                    then
                        round(1.00 / fin_movimiento_encabezado.tc,10)
                    when
                        fin_movimiento_encabezado.tc = 1.00
                        and doc_venta_encabezado.id_fin_moneda <> fin_banco.id_fin_moneda
                    then
                        trunc(fin_movimiento_encabezado.tc, 10)
                    when
                        fin_movimiento_encabezado.tc > 1.00
                        and doc_venta_encabezado.id_fin_moneda = fin_banco.id_fin_moneda
                    then
                        1
                    when
                        fin_movimiento_encabezado.tc < 1.00
                        and doc_venta_encabezado.id_fin_moneda = fin_banco.id_fin_moneda
                    then
                        1
                    when
                        fin_movimiento_encabezado.tc = 1.00
                        and doc_venta_encabezado.id_fin_moneda = fin_banco.id_fin_moneda
                    then
                        1
                    else
                        1
                end as "EquivalenciaDR",
                fin_movimiento_encabezado.tc,
                (
                    select conteo
                    from
                    (select
                        row_number() over (order by fin_movimiento_encabezado.id) conteo,
                        fin_movimiento_encabezado.id
                    from fin_movimiento_venta_referencia cobros
                        inner join fin_movimiento_encabezado
                            on fin_movimiento_encabezado.id = cobros.id_fin_movimiento_encabezado
                            and fin_movimiento_encabezado.cantidad > 0
                    where
                        cobros.id_doc_venta_encabezado = doc_venta_encabezado.id
                        and cobros.importe > 0
                    ) as datos
                    where
                        datos.id = fin_movimiento_encabezado.id
                ) as "NumParcialidad",
                0.00 "ImpPagado",
                0.00 "ImpSaldoInsoluto"
            from doc_venta_detalle
                inner join fin_movimiento_venta_referencia on fin_movimiento_venta_referencia.id_doc_venta_encabezado = doc_venta_detalle.id_doc_venta_encabezado
                inner join fin_movimiento_encabezado on fin_movimiento_encabezado.id = fin_movimiento_venta_referencia.id_fin_movimiento_encabezado
                inner join fin_banco on fin_banco.id = fin_movimiento_encabezado.id_fin_banco
                inner join doc_venta_encabezado on doc_venta_encabezado.id = doc_venta_detalle.id_doc_venta_encabezado
                inner join doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo and doc_tipo.id_doc_tipo_afecta is null   -- Sin Notas de Credito
                inner join doc_venta_encabezado_sat on doc_venta_encabezado_sat.id_doc_venta_encabezado = doc_venta_encabezado.id
                inner join fin_moneda on fin_moneda.id = doc_venta_encabezado.id_fin_moneda
                inner join fin_moneda fin_moneda_pago on fin_moneda_pago.id = fin_banco.id_fin_moneda
                inner join doc_cobro on doc_cobro.id = fin_movimiento_encabezado.id_doc_cobro
                inner join doc_cobro_sat on doc_cobro_sat.id = doc_cobro.id_doc_cobro_sat
                left  join fin_banco_catalogo on fin_banco_catalogo.id = fin_movimiento_encabezado.id_fin_banco_catalogo
            where
                fin_movimiento_encabezado.id = _id_fin_movimiento_encabezado
            group by
                doc_venta_encabezado.id,
                fin_movimiento_venta_referencia.id,
                doc_venta_encabezado_sat.id,
                doc_tipo.id,
                fin_moneda.id,
                fin_moneda_pago.id,
                fin_banco.id,
                fin_movimiento_encabezado.id,
                fin_banco_catalogo.id,
                doc_cobro_sat.id
        ), notas_credito as (
            select
                doc_venta_encabezado_extra_relacion.id_doc_venta_encabezado,
                doc_impuesto.id as id_doc_impuesto,
                trim(to_char(doc_impuesto.tasa / 100.0, '0.000000')) as "TasaOCuotaP",
                doc_impuesto_tipo.codigo as "ImpuestoDR",
                doc_impuesto_factor.codigo as "TipoFactorP",
                doc_impuesto.retencion,
                round(sum(doc_venta_detalle.cantidad * doc_venta_detalle.precio), 2) - round(sum((doc_venta_detalle.cantidad * doc_venta_detalle.precio) * (doc_venta_detalle.descuento/100.0)), 2) as "BaseDR",
                sum(doc_venta_detalle_impuesto.importe) as "ImporteDR",
                --fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(fin_movimiento_venta_referencia.id_doc_venta_encabezado) factor,
                trunc(fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(fin_movimiento_venta_referencia.id_doc_venta_encabezado), 10) factor,
                case
                    when fin_banco.id_fin_moneda = doc_venta_encabezado.id_fin_moneda then
                        -- Si las monedas son iguales la operacion continua
                        sum(doc_venta_detalle.importe) + sum(doc_venta_detalle_impuesto.importe)
                    when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 147 then
                        -- Si las monedas NO son iguales y el cobro es USD
                        sum(doc_venta_detalle.importe) + sum(doc_venta_detalle_impuesto.importe)
                        / fin_movimiento_encabezado.tc
                    when fin_banco.id_fin_moneda != doc_venta_encabezado.id_fin_moneda and fin_banco.id_fin_moneda = 101 then
                    -- Si las monedas NO son iguales y el cobro es MXN
                        sum(doc_venta_detalle.importe) + sum(doc_venta_detalle_impuesto.importe)
                        * fin_movimiento_encabezado.tc
                end as "Monto"
            from doc_venta_detalle
                inner join doc_venta_detalle_impuesto on doc_venta_detalle_impuesto.id_doc_venta_detalle = doc_venta_detalle.id
                inner join fin_movimiento_venta_referencia on fin_movimiento_venta_referencia.id_doc_venta_encabezado = doc_venta_detalle.id_doc_venta_encabezado
                inner join fin_movimiento_encabezado on fin_movimiento_encabezado.id = fin_movimiento_venta_referencia.id_fin_movimiento_encabezado
                inner join fin_banco on fin_banco.id = fin_movimiento_encabezado.id_fin_banco
                inner join doc_venta_encabezado on doc_venta_encabezado.id = doc_venta_detalle.id_doc_venta_encabezado
                inner join doc_venta_encabezado_extra on doc_venta_encabezado_extra.id_doc_venta_encabezado = doc_venta_encabezado.id
                inner join doc_venta_encabezado_extra_relacion on doc_venta_encabezado_extra_relacion.id_doc_venta_encabezado_extra = doc_venta_encabezado_extra.id
                inner join doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo and doc_tipo.id_doc_tipo_afecta is not null -- "SOLO" Notas de Credito
                inner join doc_venta_encabezado_sat on doc_venta_encabezado_sat.id_doc_venta_encabezado = doc_venta_encabezado.id
                inner join fin_moneda on fin_moneda.id = doc_venta_encabezado.id_fin_moneda
                inner join fin_moneda fin_moneda_pago on fin_moneda_pago.id = fin_banco.id_fin_moneda
                inner join doc_impuesto on doc_impuesto.id = doc_venta_detalle_impuesto.id_doc_impuesto
                inner join doc_impuesto_tipo on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                inner join doc_impuesto_factor on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
                inner join doc_cobro on doc_cobro.id = fin_movimiento_encabezado.id_doc_cobro
                inner join doc_cobro_sat on doc_cobro_sat.id = doc_cobro.id_doc_cobro_sat
                left  join sat_retencion_tipo_impuesto on sat_retencion_tipo_impuesto.id = doc_impuesto.id_sat_retencion_tipo_impuesto
                left  join fin_banco_catalogo on fin_banco_catalogo.id = fin_movimiento_encabezado.id_fin_banco_catalogo
            where
                fin_movimiento_encabezado.id = _id_fin_movimiento_encabezado
            group by
                doc_impuesto.id,
                doc_impuesto_tipo.id,
                doc_impuesto_factor.id,
                fin_movimiento_venta_referencia.id,
                doc_venta_encabezado_extra_relacion.id_doc_venta_encabezado,
                doc_venta_encabezado.id,
                doc_venta_encabezado_sat.id,
                doc_tipo.id,
                fin_moneda.id,
                fin_moneda_pago.id,
                fin_banco.id,
                fin_movimiento_encabezado.id,
                fin_banco_catalogo.id,
                doc_cobro_sat.id
        ), impuestos as (
            select
                fin_movimiento_venta_referencia.id_doc_venta_encabezado,
                doc_impuesto.id as id_doc_impuesto,
                trim(to_char(doc_impuesto.tasa / 100.0, '0.000000')) as "TasaOCuotaP",
                doc_impuesto_tipo.codigo as "ImpuestoDR",
                doc_impuesto_factor.codigo as "TipoFactorP",
                doc_impuesto.retencion,
                round(sum(doc_venta_detalle.cantidad * doc_venta_detalle.precio), 2) - round(sum((doc_venta_detalle.cantidad * doc_venta_detalle.precio) * (doc_venta_detalle.descuento/100.0)), 2) as "BaseDR",
                sum(doc_venta_detalle_impuesto.importe) as "ImporteDR",
                trunc(fin_movimiento_venta_referencia.importe / sp_doc_venta_encabezado_total_select(fin_movimiento_venta_referencia.id_doc_venta_encabezado), 10) factor,
                doc_venta_encabezado_sat.uuid as "IdDocumento"
            from doc_venta_detalle
                inner join doc_venta_detalle_impuesto on doc_venta_detalle_impuesto.id_doc_venta_detalle = doc_venta_detalle.id
                inner join fin_movimiento_venta_referencia on fin_movimiento_venta_referencia.id_doc_venta_encabezado = doc_venta_detalle.id_doc_venta_encabezado
                inner join fin_movimiento_encabezado on fin_movimiento_encabezado.id = fin_movimiento_venta_referencia.id_fin_movimiento_encabezado
                inner join doc_venta_encabezado on doc_venta_encabezado.id = doc_venta_detalle.id_doc_venta_encabezado
                inner join doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo and doc_tipo.id_doc_tipo_afecta is null   -- Sin Notas de Credito
                inner join doc_venta_encabezado_sat on doc_venta_encabezado_sat.id_doc_venta_encabezado = doc_venta_encabezado.id
                inner join doc_impuesto on doc_impuesto.id = doc_venta_detalle_impuesto.id_doc_impuesto
                inner join doc_impuesto_tipo on doc_impuesto_tipo.id = doc_impuesto.id_doc_impuesto_tipo
                inner join doc_impuesto_factor on doc_impuesto_factor.id = doc_impuesto.id_doc_impuesto_factor
            where
                fin_movimiento_encabezado.id = _id_fin_movimiento_encabezado
            group by
                fin_movimiento_venta_referencia.id,
                doc_impuesto.id,
                doc_impuesto_tipo.id,
                doc_impuesto_factor.id,
                doc_venta_encabezado_sat.id
        ),
        totales as (
            select
                round(
                    sum(case when subtotales."EquivalenciaDR" > 1.0 then
                        round(subtotales.subtotales + subtotales.impuestos - subtotales.notas_credito, 2) * subtotales."EquivalenciaDR"
                    else
                        round(subtotales.subtotales + subtotales.impuestos - subtotales.notas_credito, 2) / subtotales."EquivalenciaDR"
                    end),
                2) as total
            from (
                select
                    documentos.id_doc_venta_encabezado,
                    case when coalesce(documentos.id_doc_venta_encabezado != lag(documentos.id_doc_venta_encabezado) over (order by documentos.id_doc_venta_encabezado), true) then
                        documentos."BaseDR" * documentos.factor
                    else
                        0.0
                    end as subtotales,
                    (case when impuestos.retencion then -1.0 else 1.0 end * impuestos."ImporteDR") * documentos.factor as impuestos,
                    (coalesce(notas_credito."BaseDR", 0) + coalesce(notas_credito."ImporteDR", 0))  * documentos.factor as notas_credito,
                    documentos."EquivalenciaDR"
                from documentos
                    inner join impuestos on impuestos.id_doc_venta_encabezado = documentos.id_doc_venta_encabezado
                    left join notas_credito
                        on notas_credito.id_doc_venta_encabezado = documentos.id_doc_venta_encabezado
                        and notas_credito.id_doc_impuesto = impuestos.id_doc_impuesto
            ) as subtotales
        )
        select
            xmlelement(
                name "pago20:Pagos",
                xmlattributes(
                    '2.0' as "Version"
                ),
                xmlelement(
                    name "pago20:Totales",
                    xmlattributes(
                        round(sum(case when impuestos.retencion = false and impuestos."ImpuestoDR" = '002' and impuestos."TasaOCuotaP" = '0.160000' then
                            round(coalesce(impuestos."BaseDR" * documentos.factor, 0), 2) - round(coalesce(notas_credito."BaseDR", 0), 2)
                        end) * documentos.tc, 2) as "TotalTrasladosBaseIVA16",
                        round(sum(case when impuestos.retencion = false and impuestos."ImpuestoDR" = '002' and impuestos."TasaOCuotaP" = '0.160000' then
                            round(coalesce(impuestos."ImporteDR" * documentos.factor, 0), 2) - round(coalesce(notas_credito."ImporteDR", 0), 2)
                        end) * documentos.tc, 2) as "TotalTrasladosImpuestoIVA16",
                        round(sum(case when impuestos.retencion = true and impuestos."ImpuestoDR" = '001' then
                            round(coalesce(impuestos."ImporteDR" * documentos.factor, 0), 2) - round(coalesce(notas_credito."ImporteDR", 0), 2)
                        end) * documentos.tc, 2) as "TotalRetencionesISR",
                        round(sum(case when impuestos.retencion = true and impuestos."ImpuestoDR" = '002' then
                            round(coalesce(impuestos."ImporteDR" * documentos.factor, 0), 2) - case when notas_credito.retencion then round(coalesce(notas_credito."ImporteDR", 0), 2) else 0.0 end
                        end) * documentos.tc, 2) as "TotalRetencionesIVA",
                        round(sum(case when impuestos.retencion = true and impuestos."ImpuestoDR" = '003' then
                            round(coalesce(impuestos."ImporteDR" * documentos.factor, 0), 2) - round(coalesce(notas_credito."ImporteDR", 0), 2)
                        end) * documentos.tc, 2) as "TotalRetencionesIEPS",
                        case when impuestos."TipoFactorP" != 'Exento' then
                            round(sum(case when impuestos.retencion = false and impuestos."ImpuestoDR" = '002' and impuestos."TasaOCuotaP" = '0.000000' then
                                round(coalesce(impuestos."BaseDR" * documentos.factor, 0), 2) - round(coalesce(notas_credito."BaseDR", 0), 2)
                            end) * documentos.tc, 2)
                        end as "TotalTrasladosBaseIVA0",
                        case when impuestos."TipoFactorP" != 'Exento' then
                            round(sum(case when impuestos.retencion = false and impuestos."ImpuestoDR" = '002' and impuestos."TasaOCuotaP" = '0.000000' then
                                round(coalesce(impuestos."ImporteDR" * documentos.factor, 0), 2) - round(coalesce(notas_credito."ImporteDR", 0), 2)
                            end) * documentos.tc, 2)
                        end as "TotalTrasladosImpuestoIVA0",
                        round(sum(case when impuestos.retencion = false and impuestos."ImpuestoDR" = '002' and impuestos."TasaOCuotaP" = '0.080000' then
                            round(coalesce(impuestos."BaseDR" * documentos.factor, 0), 2) - round(coalesce(notas_credito."BaseDR", 0), 2)
                        end) * documentos.tc, 2) as "TotalTrasladosBaseIVA8",
                        round(sum(case when impuestos.retencion = false and impuestos."ImpuestoDR" = '002' and impuestos."TasaOCuotaP" = '0.080000' then
                            round(coalesce(impuestos."ImporteDR" * documentos.factor, 0), 2) - round(coalesce(notas_credito."ImporteDR", 0), 2)
                        end) * documentos.tc, 2) as "TotalTrasladosImpuestoIVA8",

                        case when impuestos."TipoFactorP" = 'Exento' then
                            round(sum(case when impuestos.retencion = false and impuestos."ImpuestoDR" = '002' and impuestos."TasaOCuotaP" = '0.000000' then
                                round(coalesce(impuestos."BaseDR" * documentos.factor, 0), 2) - round(coalesce(notas_credito."BaseDR", 0), 2)
                            end) * documentos.tc, 2)
                        end as "TotalTrasladosBaseIVAExento",
                        round(totales.total * case when documentos."MonedaP" = 'MXN' then 1 else documentos.tc end, 2) as "MontoTotalPagos"
                    )
                ),
                xmlelement(
                    name "pago20:Pago",
                    xmlattributes(
                        --==============================================================================================
                        -- Se debe registrar la fecha y hora en la que el beneficiario recibe el pago. Se expresa en la
                        -- forma aaaa-mm-ddThh:mm:ss, de acuerdo con la especificación ISO 8601. En caso de no
                        -- contar con la hora se debe registrar 12:00:00.
                        --==============================================================================================
                        documentos."FechaPago",
                        --==============================================================================================
                        -- Se debe registrar la clave correspondiente a la forma en que se recibió el pago, conforme
                        -- al catálogo formas de pago publicado en el Portal de Internet del SAT, la cual debe ser
                        -- simpre distinta a la clave 99 (Por definir).
                        --==============================================================================================
                        documentos.forma_pago as "FormaDePagoP",
                        --==============================================================================================
                        -- Se debe registrar la clave correspondiente a la moneda con la que se recibió el pago,
                        -- cuando se haya recibido el pago en moneda nacional se debe registrar MXN
                        --==============================================================================================
                        documentos."MonedaP",
                        --==============================================================================================
                        -- Se debe registrar el tipo de cambio de la moneda a la fecha en que se recibió el pago,
                        -- cuando el campo MonedaP sea diferente a MXN (Peso Mexicano), en este caso el valor de
                        -- este campo debe reflejar el número de pesos mexicanos que equivalen a una unidad de
                        -- la divisa señalada en el campo MonedaP.
                        --==============================================================================================
                        case when documentos."MonedaP" = 'MXN' then 1 else documentos.tc end as "TipoCambioP",
                        --==============================================================================================
                        -- Se debe registrar el importe del pago, este debe ser mayor a cero “0”. La suma de los
                        -- valores registrados en el nodo DoctoRelacionado, campo ImpPagado, debe ser menor o
                        -- igual que el valor de este campo.
                        --==============================================================================================
                        round(totales.total * case when documentos."MonedaP" = 'MXN' then 1 else 1 end, 2) as "Monto",
--                         sum(
--                             round(
--                                 round(documentos."BaseDR" * documentos.factor, 2)
--                                 + case when impuestos.retencion then -1 else 1 end * round(coalesce(impuestos."ImporteDR" * documentos.factor, 0), 2)
--                                 - coalesce(notas_credito."BaseDR" + notas_credito."ImporteDR", 0),
--                                 2
--                             )
--                         ) as "Monto",
                        --==============================================================================================
                        -- Se puede registrar el número de cheque, número de autorización, número de referencia,
                        -- clave de rastreo en caso de ser SPEI, línea de captura o algún número de referencia o
                        -- identificación análogo que permita identificar la operación correspondiente al pago
                        -- efectuado.
                        --==============================================================================================
                        documentos.referencia as "NumOperacion"
                        --==============================================================================================
                    ),
                    (
                        select
                            xmlagg(elemento)
                        from
                            (
                                select
                                    (
                                        xmlelement(
                                            name "pago20:DoctoRelacionado",
                                            xmlattributes(
                                                --==============================================================================================
                                                -- Se debe registrar el identificador del documento relacionado con el pago. Este dato debe
                                                -- ser un folio fiscal de Factura Electrónica.
                                                --==============================================================================================
                                                documentos."IdDocumento",
                                                --==============================================================================================
                                                -- Se puede registrar la serie del comprobante para control interno del contribuyente,
                                                -- acepta una cadena de caracteres desde 1 hasta 25.
                                                --==============================================================================================
                                                case when documentos."Serie" = '' then null else documentos."Serie" end as "Serie",
                                                --==============================================================================================
                                                -- Se puede registrar el folio del comprobante para control interno del contribuyente, acepta
                                                -- una cadena de caracteres desde 1 hasta 40.
                                                --==============================================================================================
                                                documentos."Folio",
                                                --==============================================================================================
                                                -- Se debe registrar la clave de la moneda utilizada en los importes del documento
                                                -- relacionado, cuando se usa moneda nacional o el documento relacionado no especifica la
                                                -- moneda se registra MXN (Peso Mexicano).
                                                -- Los importes registrados en los campos ImpSaldoAnt, ImpPagado e ImpSaldoInsoluto de
                                                -- esta sección, deben corresponder a esta moneda.
                                                --==============================================================================================
                                                documentos."MonedaDR",
                                                --==============================================================================================
                                                -- Es el tipo de cambio conforme con la moneda registrada en el documento relacionado.
                                                -- Este dato es requerido cuando la moneda del documento relacionado es distinta de la
                                                -- moneda de pago.
                                                --==============================================================================================
                                                case when documentos."EquivalenciaDR" = 1 then
                                                    '1'
                                                else
                                                    trim(to_char(documentos."EquivalenciaDR", '0.0000000000'))
                                                end as "EquivalenciaDR",
                                                --==============================================================================================
                                                -- Se debe registrar el número de parcialidad que corresponde al pago.
                                                --==============================================================================================
                                                documentos."NumParcialidad",
                                                --==============================================================================================
                                                -- Se debe registrar el monto del saldo insoluto de la parcialidad anterior. En el caso de que
                                                -- sea la primer parcialidad este campo debe contener el importe total del documento
                                                -- relacionado.
                                                --==============================================================================================
                                                round(
                                                    doc_venta_encabezado_saldo(documentos.id_doc_venta_encabezado, (documentos."FechaPago"::date - '1 day'::interval)::date, documentos.id_fin_movimiento_encabezado)
                                                    - coalesce(notas_credito."BaseDR" + notas_credito."ImporteDR", 0),
                                                2)  as "ImpSaldoAnt",
                                                --==============================================================================================
                                                -- Se debe registrar el importe pagado que corresponde al documento relacionado.
                                                --==============================================================================================
                                                round(
                                                    documentos."BaseDR" * documentos.factor
                                                    + sum(case when impuestos.retencion then -1 else 1 end * coalesce(impuestos."ImporteDR" * documentos.factor, 0))
                                                    - coalesce(notas_credito."BaseDR" + notas_credito."ImporteDR", 0),
                                                    2
                                                ) as "ImpPagado",
                                                --==============================================================================================
                                                -- Se debe registrar la diferencia entre el importe del saldo anterior y el monto del pago
                                                --==============================================================================================
                                                round(
                                                    doc_venta_encabezado_saldo(documentos.id_doc_venta_encabezado, (documentos."FechaPago"::date - '1 day'::interval)::date, documentos.id_fin_movimiento_encabezado)
                                                        - coalesce(notas_credito."BaseDR" + notas_credito."ImporteDR", 0),
                                                    2
                                                )
                                                - round(
                                                    documentos."BaseDR" * documentos.factor
                                                    + sum(case when impuestos.retencion then -1 else 1 end * coalesce(impuestos."ImporteDR" * documentos.factor, 0))
                                                    - coalesce(notas_credito."BaseDR" + notas_credito."ImporteDR", 0),
                                                    2
                                                ) as "ImpSaldoInsoluto",
                                                --==============================================================================================
                                                -- Se sebe registrar la clave correspondiente para indicar si el pago del documento
                                                -- relacionado es objeto o no de impuesto.
                                                -- 01	No objeto de impuesto.
                                                -- 02	Sí objeto de impuesto.
                                                -- 03	Sí objeto del impuesto y no obligado al desglose.
                                                --==============================================================================================
                                                '02' as "ObjetoImpDR"
                                                --==============================================================================================
                                            ),
                                            (
                                            xmlelement(
                                                name "pago20:ImpuestosDR",
                                                xmlagg(
                                                    case
                                                        when impuestos.retencion then
                                                            xmlelement(
                                                                name "pago20:RetencionesDR",
                                                                (
                                                                    xmlelement(
                                                                        name "pago20:RetencionDR",
                                                                        xmlattributes(
                                                                            round((impuestos."BaseDR"  * documentos.factor) - case when notas_credito.retencion then coalesce(notas_credito."BaseDR", 0) else 0.0 end, 5) as "BaseDR",
                                                                            round((impuestos."ImporteDR" * documentos.factor) - case when notas_credito.retencion then coalesce(notas_credito."ImporteDR", 0) else 0.0 end, 5) as "ImporteDR",
                                                                            impuestos."ImpuestoDR",
                                                                            impuestos."TasaOCuotaP" as "TasaOCuotaDR",
                                                                            impuestos."TipoFactorP" as "TipoFactorDR"
                                                                        )
                                                                    )
                                                                )
                                                            )
                                                        when not impuestos.retencion then
                                                            xmlelement(
                                                                name "pago20:TrasladosDR",
                                                                (
                                                                    (select
                                                                         elemento
                                                                    from
                                                                    (
                                                                        select
                                                                            xmlelement(
                                                                                name "pago20:TrasladoDR",
                                                                                xmlattributes(
                                                                                    round((impuestos."BaseDR" * documentos.factor) - coalesce(notas_credito."BaseDR", 0), 2) as "BaseDR",
                                                                                    case when impuestos."TipoFactorP" != 'Exento' then
                                                                                        round((impuestos."ImporteDR" * documentos.factor) - coalesce(notas_credito."ImporteDR", 0), 2)
                                                                                    end as "ImporteDR",
                                                                                    impuestos."ImpuestoDR",
                                                                                    case when impuestos."TipoFactorP" != 'Exento' then
                                                                                        impuestos."TasaOCuotaP"
                                                                                    end as "TasaOCuotaDR",
                                                                                    impuestos."TipoFactorP" as "TipoFactorDR"
                                                                                )
                                                                            ) as elemento
                                                                    ) as traslados
                                                                    )
                                                                )
                                                            )
                                                    end
                                                    order by impuestos.retencion desc
                                                )
                                            )
                                            )
                                        )
                                    ) as elemento
                                from documentos
                                    inner join impuestos on impuestos.id_doc_venta_encabezado = documentos.id_doc_venta_encabezado
                                    left join notas_credito on notas_credito.id_doc_venta_encabezado = documentos.id_doc_venta_encabezado
                                group by
                                    documentos.id_doc_venta_encabezado,
                                    documentos.id_fin_movimiento_encabezado,
                                    documentos."IdDocumento",
                                    documentos."NumParcialidad",
                                    documentos."EquivalenciaDR",
                                    documentos."MonedaDR",
                                    documentos."Folio",
                                    documentos."Serie",
                                    notas_credito."BaseDR",
                                    notas_credito."ImporteDR",
                                    documentos."FechaPago",
                                    documentos."BaseDR",
                                    documentos.factor
                            ) as relacionados
                    ),
                    (
                        select
                            xmlelement(
                                name "pago20:ImpuestosP",
                                xmlelement(
                                    name "pago20:RetencionesP",
                                    xmlagg(retenciones)
                                ),
                                xmlelement(
                                    name "pago20:TrasladosP",
                                    xmlagg(traslados)
                                )
                            )
                        from
                        (
                            select
                                case when not impuestos.retencion then
                                    xmlelement(
                                        name "pago20:TrasladoP",
                                        xmlattributes(
                                            case when documentos."EquivalenciaDR" > 1.0 then
                                                round(sum(round((impuestos."BaseDR" * documentos.factor) - coalesce(notas_credito."BaseDR", 0), 2)) * documentos."EquivalenciaDR", 2)
                                            else
                                               round(sum(round((impuestos."BaseDR" * documentos.factor) - coalesce(notas_credito."BaseDR", 0), 2)) / documentos."EquivalenciaDR", 2)
                                            end as "BaseP",
                                            case when impuestos."TipoFactorP" != 'Exento' then
                                                case when documentos."EquivalenciaDR" > 1.0 then
                                                    round(sum(round((impuestos."ImporteDR" * documentos.factor) - coalesce(notas_credito."ImporteDR", 0), 2)) * documentos."EquivalenciaDR", 2)
                                                else
                                                    round(sum(round((impuestos."ImporteDR" * documentos.factor) - coalesce(notas_credito."ImporteDR", 0), 2)) / documentos."EquivalenciaDR", 2)
                                                end
                                            end as "ImporteP",
                                            impuestos."ImpuestoDR" as "ImpuestoP",
                                            case when impuestos."TipoFactorP" != 'Exento' then
                                                impuestos."TasaOCuotaP"
                                            end as "TasaOCuotaP",
                                            impuestos."TipoFactorP"
                                        )
                                    )
                                end as traslados,
                                case when impuestos.retencion then
                                    xmlelement(
                                        name "pago20:RetencionP",
                                        xmlattributes(
                                            sum(round((impuestos."ImporteDR" * documentos.factor) - case when notas_credito.retencion then coalesce(notas_credito."ImporteDR", 0) else 0.0 end, 5)) as "ImporteP",
                                            impuestos."ImpuestoDR" as "ImpuestoP"
                                        )
                                    )
                                end as retenciones
                            from documentos
                                inner join impuestos on impuestos.id_doc_venta_encabezado = documentos.id_doc_venta_encabezado
                                left join notas_credito on notas_credito.id_doc_venta_encabezado = documentos.id_doc_venta_encabezado
                            group by
                                impuestos.retencion,
                                impuestos."ImpuestoDR",
                                impuestos."TasaOCuotaP",
                                impuestos."TipoFactorP",
                                documentos."EquivalenciaDR"
                        ) as impuestos
                    )
                )
            )
        from documentos
            inner join impuestos on impuestos.id_doc_venta_encabezado = documentos.id_doc_venta_encabezado
            left join notas_credito on notas_credito.id_doc_venta_encabezado = documentos.id_doc_venta_encabezado,
            totales
        group by
            documentos.tc,
            documentos."MonedaP",
            documentos.forma_pago,
            documentos.referencia,
            documentos."FechaPago",
            impuestos."TipoFactorP",
            totales.total
	);
	--==================================================================================================================
	-- Comprobante
	--==================================================================================================================
	_Comprobante := (
		select
			'<?xml version="1.0" encoding="UTF-8"?>' || E'\n' ||
			xmlelement(
			name "cfdi:Comprobante",
				xmlattributes(
					'http://www.sat.gob.mx/cfd/4' as "xmlns:cfdi",
					'http://www.sat.gob.mx/Pagos20' as "xmlns:pago20",
					'http://www.w3.org/2001/XMLSchema-instance' as "xmlns:xsi",
					'http://www.sat.gob.mx/cfd/4 http://www.sat.gob.mx/sitio_internet/cfd/4/cfdv40.xsd http://www.sat.gob.mx/Pagos20 http://www.sat.gob.mx/sitio_internet/cfd/Pagos/Pagos20.xsd' as "xsi:schemaLocation",
					'4.0' as "Version",
					'01' as "Exportacion",
					case when Registro.prefijo = '' then null else Registro.prefijo end as "Serie",
					Registro.folio as "Folio",
					replace(to_char(Registro.fecha_actual, 'YYYY-MM-DD HH24:MI:SS'), ' ', 'T') as "Fecha",
					'' as "Sello",
					Registro.numero_certificado as "NoCertificado",
					'' as "Certificado",
					0 as "SubTotal",
					'XXX' as "Moneda",
					0 as "Total",
					'P' as "TipoDeComprobante",
					Registro.lugar_expedicion as "LugarExpedicion"
				),
				_Relacionados,
				_Emisor,
				_Receptor,
				xmlelement(name "cfdi:Conceptos",
					null,
					_Conceptos
				),
				xmlelement(name "cfdi:Complemento",
					null,
					_ComplementoPagos
				)
			)::text
		);
	with tbl(p_xml) as (
        select sp_hexadecimal_texto(_Comprobante)::xml
        )
    select
        unnest(xpath('//*/@MontoTotalPagos', p_xml, '{{pago20,http://www.sat.gob.mx/Pagos20}}'))::varchar::numeric
    from tbl
    into _MontoTotalPagos;
    if(trunc(Registro.cantidad, 0) <> trunc(_MontoTotalPagos,0)) then
        raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">' ||
				'MontoTotalPagos no coincide contra el total del movimiento financiero' ||
				'Movimiento: ' || trim(to_char(round(Registro.cantidad, 2), '999,999,999.00')) ||
				'XML: ' || trim(to_char(round(_MontoTotalPagos, 2), '999,999,999.00')) ||
				'</span>';
    end if;
	update fin_movimiento_encabezado set fecha_registro = Registro.fecha_actual where id = _id_fin_movimiento_encabezado;
	_Comprobante = replace(_Comprobante, '<pago20:RetencionesDR/>', '');
	_Comprobante = replace(_Comprobante, '<pago20:RetencionesP/>', '');
	_Comprobante = replace(_Comprobante, '</pago20:RetencionesDR><pago20:RetencionesDR>', '');
	_Comprobante = replace(_Comprobante, '</pago20:TrasladosDR><pago20:TrasladosDR>', '');
	return sp_hexadecimal_texto(_Comprobante);
END;
$$;