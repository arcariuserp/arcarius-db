/*
    funcion para leer los conceptos de un XML y generar las partidas correspondientes
    y los impuestos de cada partida, para tabla con_gasto_partida

    estos datos son para posible verificacion de conceptos del SAT de su catalogo de productos y servicios, asi como los impuestos que se aplican a cada concepto
*/

create function stp_con_gasto_partida(numeroarchivo bigint) returns bigint
	language plpgsql
as $$
declare
	ArchivoXML xml;
	Registro record;
	Locales record;
	RegistroPartida record;
	RegistroImpuesto record;
	RegistroImpLocal record;
	Impuestos record;
	Retenciones record;
	NumeroPartida bigint;
	RegistroGasto record;
begin
	--==================================================================================================================
	-- Leemos el Numero del detalle para obtener los Impuestos permitidos en el registro original
	--==================================================================================================================
		select
			con_gasto_catalogo.descripcion,
			con_gasto_detalle.id_con_gasto_catalogo
		from con_gasto_detalle_archivo
			inner join con_gasto_detalle on con_gasto_detalle.id = con_gasto_detalle_archivo.id_con_gasto_detalle
			inner join con_gasto_catalogo on con_gasto_catalogo.id = con_gasto_detalle.id_con_gasto_catalogo
		where
			con_gasto_detalle_archivo.id = NumeroArchivo
		into RegistroGasto;
	--==================================================================================================================
	-- Leemos el xml por nodo de concepto
	--==================================================================================================================
	raise notice 'NumeroArchivo: %', NumeroArchivo;
	for Registro in
		WITH tbl(p_xml) AS (
			select
				replace(
					('<cfdi:Comprobante' || split_part(convert_from(('\x' || encode(archivo::bytea, 'hex'))::bytea, 'UTF8'), '<cfdi:Comprobante', 2)),
					'xmlns:schemaLocation', 'xsi:schemaLocation'		-- Para efectos de corregir el nodo registrofiscal
				)::xml,
				con_gasto_detalle.id,
				con_gasto_detalle.uuid
			from con_gasto_detalle_archivo
				inner join con_gasto_detalle on con_gasto_detalle.id = con_gasto_detalle_archivo.id_con_gasto_detalle
			where
				con_gasto_detalle_archivo.id = NumeroArchivo
				and con_gasto_detalle_archivo.nombre ilike '%.xml'
			)
		SELECT
			id,
			uuid,
			unnest(xpath('//cfdi:Comprobante/cfdi:Conceptos/cfdi:Concepto', p_xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}}')) Concepto
		FROM tbl
	loop
		--==============================================================================================================
		-- Obtenemos los datos de cada uno de los conceptos y los agregamos a la tabla
		--==============================================================================================================
		select
			unnest(xpath('//cfdi:Concepto/@ClaveProdServ', Registro.Concepto, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar ClaveProdServ,
			unnest(xpath('//cfdi:Concepto/@Cantidad', Registro.Concepto, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar::numeric Cantidad,
			unnest(xpath('//cfdi:Concepto/@ValorUnitario', Registro.Concepto, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar::numeric ValorUnitario,
			unnest(xpath('//cfdi:Concepto/@Descuento', Registro.Concepto, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar::numeric Descuento,
			unnest(xpath('//cfdi:Concepto/@Importe', Registro.Concepto, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar::numeric Importe,
			unnest(xpath('//cfdi:Concepto/@Descripcion', Registro.Concepto, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar Descripcion
		--from Registro.Concepto
		into RegistroPartida;
		insert into con_gasto_partida(id_con_gasto_detalle, id_sat_claveprodserv, cantidad, precio, descuento, descripcion, importe)
		values(
			Registro.id,
			(select id from sat_claveprodserv where codigo = RegistroPartida.ClaveProdServ),
			RegistroPartida.Cantidad,
			RegistroPartida.ValorUnitario,
			RegistroPartida.Descuento,
			RegistroPartida.Descripcion,
			RegistroPartida.Importe
		) returning id
		into NumeroPartida;
		--==============================================================================================================
		-- Si creamos la partida entonces verificamos la existencia del nodo de impuesto trasladados y lo procesamos
		--==============================================================================================================
		if coalesce(NumeroPartida, -1) > 0 then
			if xpath_exists('//cfdi:Concepto/cfdi:Impuestos/cfdi:Traslados/cfdi:Traslado', Registro.Concepto, '{{cfdi,http://www.sat.gob.mx/cfd/3}}') then
				--======================================================================================================
				-- Obtenemos el nodo de Traslado con su registros
				--======================================================================================================
				raise notice '%', Registro.Concepto;
				for Impuestos in
					WITH tbl(p_xml) AS (
						select Registro.Concepto::xml
					)
					SELECT
						unnest(xpath('//cfdi:Traslados/cfdi:Traslado', p_xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}}')) as xml
					FROM tbl
				loop
					raise notice '==========================================%', Impuestos.xml;
					SELECT
						unnest(xpath('//cfdi:Traslado/@Impuesto', Impuestos.xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar Impuesto,
						unnest(xpath('//cfdi:Traslado/@TipoFactor', Impuestos.xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar TipoFactor,
						unnest(xpath('//cfdi:Traslado/@Base', Impuestos.xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar::numeric base,
						unnest(xpath('//cfdi:Traslado/@TasaOCuota', Impuestos.xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar::numeric TasaOCuota,
						unnest(xpath('//cfdi:Traslado/@Importe', Impuestos.xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar::numeric importe
					into RegistroImpuesto;
					
					raise notice '%', RegistroImpuesto.Impuesto;
					raise notice '%', RegistroImpuesto.TipoFactor;
					raise notice '%', RegistroImpuesto.TasaOCuota;
					insert into con_gasto_partida_impuesto(id_con_gasto_partida, id_doc_impuesto, base, importe)
					values (
						NumeroPartida,
						(
							select id
							from doc_impuesto
							where
								id_doc_impuesto_tipo = (select id from doc_impuesto_tipo where codigo = RegistroImpuesto.Impuesto)
								and id_doc_impuesto_factor = (select id from doc_impuesto_factor where codigo = RegistroImpuesto.TipoFactor)
								and tipo in(2,3)	-- 1.Venta, 2.Compra, 3.Gastos
								and retencion = false
								and round(tasa_sat, 1) = round(coalesce(RegistroImpuesto.TasaOCuota, 0), 3) * 100.0
								and descripcion not ilike '%NO DEDUCIBLE%'
								--and id in(select id_doc_impuesto from con_gasto_impuesto where id_con_gasto_catalogo = RegistroGasto.id_con_gasto_catalogo)
						),
						RegistroImpuesto.base,
						RegistroImpuesto.importe
						
					);
				end loop;
			end if;
		end if;
		--==============================================================================================================
		-- Si creamos la partida entonces verificamos la existencia del nodo de impuesto Retenciones y lo procesamos
		--==============================================================================================================
		if coalesce(NumeroPartida, -1) > 0 then
			if xpath_exists('//cfdi:Concepto/cfdi:Impuestos/cfdi:Retenciones/cfdi:Retencion', Registro.Concepto, '{{cfdi,http://www.sat.gob.mx/cfd/3}}') then
				--======================================================================================================
				-- Obtenemos el nodo de Retenido con su registros
				--======================================================================================================
				raise notice '%', Registro.Concepto;
				for Retenciones in
					WITH tbl(p_xml) AS (
						select Registro.Concepto::xml
					)
					SELECT
						unnest(xpath('//cfdi:Retenciones/cfdi:Retencion', p_xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}}')) as xml
					FROM tbl
				loop
					SELECT
						unnest(xpath('//cfdi:Retencion/@Impuesto', Retenciones.xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar Impuesto,
						unnest(xpath('//cfdi:Retencion/@TipoFactor', Retenciones.xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar TipoFactor,
						unnest(xpath('//cfdi:Retencion/@Base', Retenciones.xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar::numeric base,
						unnest(xpath('//cfdi:Retencion/@TasaOCuota', Retenciones.xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar::numeric TasaOCuota,
						unnest(xpath('//cfdi:Retencion/@Importe', Retenciones.xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}}'))::varchar::numeric importe
					into RegistroImpuesto;
					raise notice '%', RegistroImpuesto.Impuesto;
					raise notice '%', RegistroImpuesto.TipoFactor;
					raise notice '%', RegistroImpuesto.TasaOCuota;
					insert into con_gasto_partida_impuesto(id_con_gasto_partida, id_doc_impuesto, base, importe)
					values (
						NumeroPartida,
						(
							select id
							from doc_impuesto
							where
								id_doc_impuesto_tipo = (select id from doc_impuesto_tipo where codigo = RegistroImpuesto.Impuesto)
								and id_doc_impuesto_factor = (select id from doc_impuesto_factor where codigo = RegistroImpuesto.TipoFactor)
								and tipo in(2,3)	-- 1.Venta, 2.Compra, 3.Gastos
								and retencion = true
								and round(tasa_sat, 1) = round(coalesce(RegistroImpuesto.TasaOCuota, 0), 3) * 100.0
								and descripcion not ilike '%NO DEDUCIBLE%'
								--and id in(select id_doc_impuesto from con_gasto_impuesto where id_con_gasto_catalogo = RegistroGasto.id_con_gasto_catalogo)
						),
						RegistroImpuesto.base,
						RegistroImpuesto.importe
						
					);
				end loop;
			end if;
		end if;
	end loop;
	--==================================================================================================================
	-- Obtenemos el XML completo
	--==================================================================================================================
		WITH tbl(p_xml, p_id, p_uuid) AS (
			select
				replace(
					('<cfdi:Comprobante' || split_part(convert_from(('\x' || encode(archivo::bytea, 'hex'))::bytea, 'UTF8'), '<cfdi:Comprobante', 2)),
					'xmlns:schemaLocation', 'xsi:schemaLocation'		-- Para efectos de corregir el nodo registrofiscal
				)::xml archivo,
				con_gasto_detalle.id,
				con_gasto_detalle.uuid
			from con_gasto_detalle_archivo
				inner join con_gasto_detalle on con_gasto_detalle.id = con_gasto_detalle_archivo.id_con_gasto_detalle
			where
				con_gasto_detalle_archivo.id = NumeroArchivo
				and con_gasto_detalle_archivo.nombre ilike '%.xml'
			)
		SELECT
			*
		FROM tbl
		into ArchivoXML;
	--==================================================================================================================
	-- Si creamos la partida entonces verificamos la existencia del nodo de impuesto Locales
	--==================================================================================================================
	if coalesce(NumeroPartida, -1) > 0 then
		if xpath_exists(
			'//cfdi:Complemento/implocal:ImpuestosLocales/implocal:TrasladosLocales',
			ArchivoXML,
			'{{cfdi,http://www.sat.gob.mx/cfd/3}, {implocal, http://www.sat.gob.mx/implocal}}'
		) then
			--==========================================================================================================
			-- Obtenemos el nodo de Retenido con su registros
			--==========================================================================================================
			for Locales in
				WITH tbl(p_xml) AS (
					select ArchivoXML::xml
				)
				SELECT
					unnest(xpath(
						'//cfdi:Complemento/implocal:ImpuestosLocales',
						p_xml,
						'{{cfdi,http://www.sat.gob.mx/cfd/3}, {implocal, http://www.sat.gob.mx/implocal}}'
						)
					) as xml
				FROM tbl
			loop
				SELECT
					unnest(xpath('//implocal:TrasladosLocales/@ImpLocTrasladado', Locales.xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}, {implocal, http://www.sat.gob.mx/implocal}}'))::varchar ImpLocTrasladado,
					unnest(xpath('//implocal:TrasladosLocales/@TasadeTraslado', Locales.xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}, {implocal, http://www.sat.gob.mx/implocal}}'))::varchar::numeric TasadeTraslado,
					unnest(xpath('//implocal:TrasladosLocales/@Importe', Locales.xml, '{{cfdi,http://www.sat.gob.mx/cfd/3}, {implocal, http://www.sat.gob.mx/implocal}}'))::varchar::numeric Importe
				into RegistroImpLocal;
				raise notice '%', RegistroImpLocal.ImpLocTrasladado;
				raise notice '%', RegistroImpLocal.TasadeTraslado;
				raise notice '%', RegistroImpLocal.Importe;
				insert into con_gasto_partida_impuesto(id_con_gasto_partida, id_doc_impuesto, base, importe)
				values (
					NumeroPartida,
					(
						select id
						from doc_impuesto
						where
							id_doc_impuesto_tipo = (select id from doc_impuesto_tipo where codigo = '999')
							and id_doc_impuesto_factor = (select id from doc_impuesto_factor where codigo = 'Tasa')
							and tipo in(2,3)	-- 1.Venta, 2.Compra, 3.Gastos
							and round(tasa_sat, 1) = round(coalesce(RegistroImpLocal.TasadeTraslado, 0), 3)
					),
					round((RegistroImpLocal.Importe / RegistroImpLocal.TasadeTraslado) * 100.0, 2),
					RegistroImpLocal.Importe
					
				);
			end loop;
		end if;
	end if;
	--==================================================================================================================
	-- Regresamos respuesta
	--==================================================================================================================
	return NumeroArchivo;
	exception when others then
		if SQLSTATE = '23502' then
			raise exception SQLSTATE '23502' using
				message = '<span style=font-size:14px>' ||
					'El ID: ' || NumeroArchivo ||
					'<br><font color=#8B0000><b>Posibles causas:</b></font>Los impuestos no estan configurados de manera correcta!' ||
					'<br>Error:' || SQLERRM ||
					'<br>Estado:' || SQLSTATE ||
					'<br>Es posible que el impuesto no este siendo Identificado, confirma que el gastos tenga relacionado el impuesto que esta dentro de este XML.'
					'</span>';
		elseif SQLSTATE = '23502' then
		
		else
			raise exception SQLSTATE 'E0002' using
				message = '<span style=font-size:14px>' ||
					'Estado: ' || SQLSTATE || ' Error:' || SQLERRM ||
					'<br>El ID: ' || NumeroArchivo ||
					'<br><font color=#8B0000><b>Posibles causas:</b></font> El XMl no esta formado de manera correcta!' ||
					'</span>';
		end if;
		return false;
		
end;
$$;