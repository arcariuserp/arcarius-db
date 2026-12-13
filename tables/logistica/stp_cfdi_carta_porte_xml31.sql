/*
    funcion para la generación del XML para psterior timbrado de carta porte
    version 3.1
*/

create or replace function stp_cfdi_carta_porte_xml31(_id bigint) returns text
	language plpgsql
as $$
DECLARE
	Documento record;
    RegistroCliente record;
    _Relacionados xml;
    _Emisor xml;
    _Receptor xml;
    _CartaPorte xml;
    _Conceptos xml;
    _Comprobante text;
BEGIN
	--==================================================================================================================
	-- Nombre: Jose Angeles
	-- fecha: 2024-07-17
	-- Observaciones: Generacion de información del documento de Carta Porte en su vesion 3.1 que aplica a partir del
	-- 17 de julio de 2024
	--==================================================================================================================
	select
		 doc_tipo.id_conf_empresa,
		 conf_empresa.rfc,
		 conf_empresa.codigo,
		 doc_tipo.numero_certificado,
		 doc_tipo.prefijo,
		 log_planifica.folio,
		 log_planifica.fecha,
		 log_planifica.id_cliente_domicilio,
		 log_planifica.idccp
	from log_planifica
		inner join doc_tipo on doc_tipo.id = 1046
		inner join conf_empresa on conf_empresa.id = doc_tipo.id_conf_empresa
	where log_planifica.id = _id
	into Documento;
    --==================================================================================================================
    -- Relacionados
    --==================================================================================================================
    _Relacionados := (
        with data as (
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
                                relaciones.uuid as "UUID"
                            ),
                            null
                        ))
                    ) as elemento

            from (
            select
                sat_tipo_relacion.codigo,
                doc_venta_encabezado_sat.uuid
            from log_planifica_relacion
                inner join log_planifica on  log_planifica.id = log_planifica_relacion.id_log_planifica
                inner join sat_tipo_relacion on  sat_tipo_relacion.id =  log_planifica_relacion.id_sat_tipo_relacion
                inner join doc_venta_encabezado on doc_venta_encabezado.id = log_planifica_relacion.id_doc_venta_encabezado_relacion
                inner join doc_venta_encabezado_sat on doc_venta_encabezado_sat.id_doc_venta_encabezado =  doc_venta_encabezado.id
            where log_planifica_relacion.id_log_planifica = _id    -- Log planifica
            group by
                sat_tipo_relacion.codigo,
                doc_venta_encabezado_sat.uuid
            union all
            select
                sat_tipo_relacion.codigo,
                log_planifica_sat.uuid
            from log_planifica_relacion
                inner join log_planifica on  log_planifica.id = log_planifica_relacion.id_log_planifica
                inner join sat_tipo_relacion on  sat_tipo_relacion.id =  log_planifica_relacion.id_sat_tipo_relacion
                inner join log_planifica planifica on planifica.id = log_planifica_relacion.id_log_planifica_relacion
                inner join log_planifica_sat on log_planifica_sat.id_log_planifica = planifica.id
            where log_planifica_relacion.id_log_planifica = _id    -- Log planifica
            group by
                sat_tipo_relacion.codigo,
                log_planifica_sat.uuid
            ) relaciones
            group by relaciones.codigo
        )
        select
            --xmlelement(
            --	    name "cfdi:CfdiRelacionados",
                    data.elemento
        --	)
        from data
	);
    -- --==================================================================================================================
    -- Emisor
    --==================================================================================================================
    _Emisor := (
        select
        	xmlelement(
        		name "cfdi:Emisor",
				xmlattributes(
					conf_empresa.rfc as "Rfc",
					replace(replace(conf_empresa.nombre, ',', ''), '.', '') as "Nombre",
					sat_regimenfiscal.codigo as "RegimenFiscal"
				),
				null
			)
		from public.conf_empresa
			inner join public.sat_regimenfiscal on sat_regimenfiscal.id = conf_empresa.id_sat_regimenfiscal
		where
			conf_empresa.id =Documento.id_conf_empresa
    );
    --==================================================================================================================
    -- Receptor
    --==================================================================================================================
    select
        colonia.codigopostal,
        sat_regimenfiscal.codigo,
    	cliente.rfc,
		trim(cliente.nombre || ' ' || cliente.paterno || ' ' || cliente.materno) as Nombre,
		pais.c_pais as ResidenciaFiscal
    from public.cliente
		inner join public.cliente_domicilio on cliente_domicilio.id_cliente = cliente.id
		inner join public.colonia on colonia.id = cliente_domicilio.id_colonia
		inner join public.sat_regimenfiscal on sat_regimenfiscal.id = cliente.id_sat_regimenfiscal
		inner join public.municipio on municipio.id = cliente_domicilio.id_municipio
		inner join public.estado on estado.id = municipio.id_estado
		inner join public.pais on pais.id = estado.id_pais
    where
    	cliente_domicilio.id = Documento.id_cliente_domicilio
    into RegistroCliente;
    raise notice 'RegistroCliente: %', RegistroCliente;
    --==================================================================================================================
    -- Para Traslado para Autotransporte, unicamente carta porte sin formar parte de una factura
    _Receptor := (
        select
        	xmlelement(
        		name "cfdi:Receptor",
					xmlattributes(
                        conf_empresa.codigo as "DomicilioFiscalReceptor",
                        sat_regimenfiscal.codigo as "RegimenFiscalReceptor",
                        conf_empresa.rfc as "Rfc",
                        conf_empresa.Nombre as "Nombre",
                        'S01' as "UsoCFDI"		-- Por Definir
                    ),
				null
 			)
 		from public.conf_empresa
			inner join public.sat_regimenfiscal on sat_regimenfiscal.id = conf_empresa.id_sat_regimenfiscal
		where
			conf_empresa.id = Documento.id_conf_empresa
    );
    raise notice '_Receptor: %', _Receptor;
    --==================================================================================================================
    -- Validaciones de existencia del Receptor
    --==================================================================================================================
    if (_Receptor is null) then
        raise exception SQLSTATE 'E0002' using
            message = '<span style="font-size:14px">' ||
                      'Al parecer el Cliente tiene información incompleta' ||
                      '<br><font color=#8B0000><b>Posibles Soluciones:</b></font> Confirma que los datos del cliente estan completos' ||
                      '</span>';
        return false;
    end if;
    --==================================================================================================================
    -- Conceptos
    --==================================================================================================================
	_Conceptos := (
		select
			xmlagg(
				xmlelement(
					name "cfdi:Concepto",
					xmlattributes(
					    '01' as "ObjetoImp",
						log_planifica_detalle.cantidad as "Cantidad",
						sat_claveprodservcp.codigo as "ClaveProdServ",
						sat_claveunidad.codigo as "ClaveUnidad",
						log_planifica_detalle.descripcion as "Descripcion",
						round(log_planifica_detalle.cantidad * log_planifica_detalle.precio, 2) as "Importe",
						producto_unidad.descripcion as "Unidad",
						round(log_planifica_detalle.precio, 2) as "ValorUnitario"
					)
				)
				order by
					log_planifica_detalle.id
			)
		from public.log_planifica_detalle
		    inner join public.producto_unidad on producto_unidad.id = log_planifica_detalle.id_producto_unidad
            inner join public.sat_claveunidad on sat_claveunidad.id = producto_unidad.id_sat_claveunidad
			inner join public.sat_claveprodservcp on sat_claveprodservcp.id = log_planifica_detalle.id_sat_claveprodservcp
		where
			log_planifica_detalle.id_log_planifica = _id
    );
    --==================================================================================================================
    -- Complemento
    --==================================================================================================================
    _CartaPorte := (
		select
			xmlelement(
				name "cartaporte31:CartaPorte",
				xmlattributes(
				  log_planifica.distancia as "TotalDistRec",
					case when coalesce(log_planifica.internacional, false) then 'Sí' else 'No' end as "TranspInternac",
					case when coalesce(log_planifica.internacional, false) then log_planifica.entrada_salida_merc end as "EntradaSalidaMerc",
					case when coalesce(log_planifica.internacional, false) then pais_origen_destino.c_pais end as "PaisOrigenDestino",
					case when coalesce(log_planifica.internacional, false) then via_entrada_salida.codigo end as "ViaEntradaSalida",
					'3.1' as "Version",
					Documento.idccp AS "IdCCP",
					case when sat_registro_istmo_origen.id is not null or sat_registro_istmo_destino.id is not null then 'Sí' end as "RegistroISTMO",
					case when sat_registro_istmo_origen.id is not null then sat_registro_istmo_origen.codigo end as "UbicacionPoloOrigen",
					case when sat_registro_istmo_destino.id is not null then sat_registro_istmo_destino.codigo end as "UbicacionPoloDestino"
				),
				case when coalesce(log_planifica.internacional, false) then
					xmlelement(
						name "cartaporte31:RegimenesAduaneros",
						(
							select xmlagg(
								xmlelement(
									name "cartaporte31:RegimenAduaneroCCP",
									xmlattributes(regimen.codigo as "RegimenAduanero")
								) order by relacion.id
							)
							from public.log_planifica_regimen_aduanero relacion
							inner join public.sat_regimen_aduanero regimen on regimen.id = relacion.id_sat_regimenaduanero
								and current_date between regimen.inicial and coalesce(regimen.final, current_date)
							where relacion.id_log_planifica = log_planifica.id
						)
					)
				end,
				xmlelement(
					name "cartaporte31:Ubicaciones",
					xmlelement(
						name "cartaporte31:Ubicacion",
						xmlattributes(
							to_char(log_planifica.fecha_inicial, 'yyyy-MM-dd') || 'T' || to_char(log_planifica.hora_inicial, 'HH24:MI:SS') as "FechaHoraSalidaLlegada",
							log_planifica.remitente_rfc as "RFCRemitenteDestinatario",
							'Origen' as "TipoUbicacion"
						),
						xmlelement(
							name "cartaporte31:Domicilio",
							xmlattributes(
								log_planifica.remitente_calle as "Calle",
								log_planifica.remitente_num_ext as "NumeroExterior",
								log_planifica.remitente_codigopostal as "CodigoPostal",
								remitente_colonia.c_colonia as "Colonia",
								remitente_codigopostal.estado as "Estado",
								case when coalesce(remitente_codigopostal.localidad, '') != '' then remitente_codigopostal.localidad end as "Localidad",
								remitente_codigopostal.municipio as "Municipio",
								remitente_pais.c_pais as "Pais"
							)
						)
					),
					xmlelement(
						name "cartaporte31:Ubicacion",
						xmlattributes(
							log_planifica.distancia as "DistanciaRecorrida",
							to_char(log_planifica.fecha_final, 'yyyy-MM-dd') || 'T' || to_char(log_planifica.hora_final, 'HH24:MI:SS') as "FechaHoraSalidaLlegada",
							log_planifica.destinatario_rfc as "RFCRemitenteDestinatario",
							'Destino' as "TipoUbicacion"
						),
						xmlelement(
							name "cartaporte31:Domicilio",
							xmlattributes(
								log_planifica.destinatario_calle as "Calle",
								log_planifica.destinatario_num_ext as "NumeroExterior",
								log_planifica.destinatario_codigopostal as "CodigoPostal",
								destinatario_colonia.c_colonia as "Colonia",
								destinatario_codigopostal.estado as "Estado",
								case when coalesce(destinatario_codigopostal.localidad, '') != '' then destinatario_codigopostal.localidad end as "Localidad",
								destinatario_codigopostal.municipio as "Municipio",
								destinatario_pais.c_pais as "Pais"
							)
						)
					)
				),
                xmlelement(
                    name "cartaporte31:Mercancias",
                    xmlattributes(
                        count(log_planifica_detalle.id) as "NumTotalMercancias",
                        sum(log_planifica_detalle.peso) as "PesoBrutoTotal",
                        'KGM' as "UnidadPeso"
                    ),
                    xmlagg(
                        xmlelement(
                            name "cartaporte31:Mercancia",
                            xmlattributes(
                                sat_claveprodservcp.codigo as "BienesTransp",
                                log_planifica_detalle.cantidad as "Cantidad",
                                sat_claveunidad.codigo as "ClaveUnidad",
                                log_planifica_detalle.descripcion as "Descripcion",
                                case
                                    when sat_claveprodservcp.peligroso = '1' then 'Sí'
                                    when sat_claveprodservcp.peligroso = '0,1'
                                         and log_planifica_detalle.id_sat_materialpeligroso is not null then 'Sí'
                                    when sat_claveprodservcp.peligroso = '0,1' then 'No'
                                end as "MaterialPeligroso",
                                case when sat_claveprodservcp.peligroso = '1'
                                           or (sat_claveprodservcp.peligroso = '0,1'
                                               and log_planifica_detalle.id_sat_materialpeligroso is not null)
                                     then sat_peligroso_detalle.codigo end as "CveMaterialPeligroso",
                                case when sat_claveprodservcp.peligroso = '1'
                                           or (sat_claveprodservcp.peligroso = '0,1'
                                               and log_planifica_detalle.id_sat_materialpeligroso is not null)
                                     then sat_tipoembalaje.codigo end as "Embalaje",
                                case when sat_claveprodservcp.peligroso = '1'
                                           or (sat_claveprodservcp.peligroso = '0,1'
                                               and log_planifica_detalle.id_sat_materialpeligroso is not null)
                                     then log_planifica_detalle.descripembalaje end as "DescripEmbalaje",
                                fin_moneda.simbolo2 as "Moneda",
                                log_planifica_detalle.peso as "PesoEnKg",
                                log_planifica_detalle.costo as "ValorMercancia",
                                case when coalesce(log_planifica.internacional, false)
                                     then tipo_materia.codigo end as "TipoMateria",
                                case when coalesce(log_planifica.internacional, false) and tipo_materia.codigo = '05'
                                     then comercio_exterior.descripcion_materia end as "DescripcionMateria",
                                cofepris.sector_cofepris as "SectorCOFEPRIS",
                                case when cofepris.sector_cofepris in ('02', '05')
                                     then cofepris.nombre_ingrediente_activo end as "NombreIngredienteActivo",
                                case when cofepris.sector_cofepris in ('02', '04')
                                     then cofepris.nom_quimico end as "NomQuimico",
                                case when cofepris.sector_cofepris in ('01', '03')
                                     then cofepris.denominacion_generica_prod end as "DenominacionGenericaProd",
                                case when cofepris.sector_cofepris in ('01', '03')
                                     then cofepris.denominacion_distintiva_prod end as "DenominacionDistintivaProd",
                                case when cofepris.sector_cofepris in ('01', '02', '03')
                                     then cofepris.fabricante end as "Fabricante",
                                case when cofepris.sector_cofepris in ('01', '02', '03')
                                     then to_char(cofepris.fecha_caducidad, 'YYYY-MM-DD') end as "FechaCaducidad",
                                case when cofepris.sector_cofepris in ('01', '02', '03')
                                     then cofepris.lote_medicamento end as "LoteMedicamento",
                                case when cofepris.sector_cofepris in ('01', '02', '03')
                                     then cofepris.forma_farmaceutica end as "FormaFarmaceutica",
                                case when cofepris.sector_cofepris in ('01', '02', '03')
                                     then cofepris.condiciones_esp_transp end as "CondicionesEspTransp",
                                case when cofepris.sector_cofepris in ('01', '03')
                                     then cofepris.registro_sanitario_folio_autorizacion end as "RegistroSanitarioFolioAutorizacion",
                                case when log_planifica.internacional and log_planifica.entrada_salida_merc = 'Entrada'
                                           and cofepris.sector_cofepris in ('01', '02', '03')
                                     then cofepris.permiso_importacion end as "PermisoImportacion",
                                case when log_planifica.internacional and log_planifica.entrada_salida_merc = 'Entrada'
                                           and cofepris.sector_cofepris in ('01', '02', '04', '05')
                                     then cofepris.folio_impo_vucem end as "FolioImpoVUCEM",
                                case when cofepris.sector_cofepris = '04'
                                     then cofepris.num_cas end as "NumCAS",
                                case when log_planifica.internacional and log_planifica.entrada_salida_merc = 'Entrada'
                                           and cofepris.sector_cofepris = '04'
                                     then cofepris.razon_social_emp_imp end as "RazonSocialEmpImp",
                                case when cofepris.sector_cofepris = '05'
                                     then cofepris.num_reg_san_plag_cofepris end as "NumRegSanPlagCOFEPRIS",
                                case when cofepris.sector_cofepris = '05'
                                     then cofepris.datos_fabricante end as "DatosFabricante",
                                case when cofepris.sector_cofepris = '05'
                                     then cofepris.datos_formulador end as "DatosFormulador",
                                case when cofepris.sector_cofepris = '05'
                                     then cofepris.datos_maquilador end as "DatosMaquilador",
                                case when cofepris.sector_cofepris = '05'
                                     then cofepris.uso_autorizado end as "UsoAutorizado"
                            ),
                            case when coalesce(log_planifica.internacional, false) then (
                                select xmlagg(
                                    xmlelement(
                                        name "cartaporte31:DocumentacionAduanera",
                                        xmlattributes(
                                            tipo_documento.codigo as "TipoDocumento",
                                            case when tipo_documento.codigo = '01' then documento.num_pedimento end as "NumPedimento",
                                            case when tipo_documento.codigo <> '01' then documento.ident_doc_aduanero end as "IdentDocAduanero",
                                            case when tipo_documento.codigo = '01' then documento.rfc_impo end as "RFCImpo"
                                        )
                                    ) order by documento.id
                                )
                                from public.log_planifica_detalle_documentacion_aduanera documento
                                inner join public.sat_documento_aduanero tipo_documento
                                    on tipo_documento.id = documento.id_sat_documentoaduanero
                                    and current_date between tipo_documento.inicial and coalesce(tipo_documento.final, current_date)
                                where documento.id_log_planifica_detalle = log_planifica_detalle.id
                            ) end
                        )
                    ),
                    xmlelement(
                        name "cartaporte31:Autotransporte",
                        xmlattributes(
                            con_activo.permiso_sct as "NumPermisoSCT",	    -- Atributo requerido para registrar el número del permiso otorgado por la SCT o la autoridad correspondiente, al autotransporte utilizado para el traslado de los bienes y/o mercancías.
                            sat_TipoPermiso.codigo as "PermSCT"             -- Atributo opcional para registrar la clave del permiso proporcionado por la SCT, la cual debe corresponder con la embarcación que se está utilizando para el traslado de los bienes y/o mercancías, de acuerdo al catálogo correspondiente.    Opcional
                        ),
                        xmlelement(
                            name "cartaporte31:IdentificacionVehicular",
                            xmlattributes(
                                con_activo.anio as "AnioModeloVM",                          -- con_activo.AnioModeloVM
                                sat_configautotransporte.codigo as "ConfigVehicular",       -- no se encutra en el instructivo
                                con_activo.matricula as "PlacaVM",
                                round(((sum(log_planifica_detalle.peso) + con_activo.pesobruto) /1000), 2) as "PesoBrutoVehicular"          -- >Atributo requerido para indicar en toneladas el peso bruto vehicular permitido del autotransporte de acuerdo a la NOM-SCT-012-2017 que es utilizado para realizar el traslado de los bienes y/o mercancías.
                            )
                        ),
                        (
                        select
                            xmlelement(
                                name "cartaporte31:Seguros",
                                xmlattributes(
                                    con_activo_seguro.numero as "PolizaRespCivil",
                                    substring(hos_seguro_empresa.descripcion, 1, 50) as "AseguraRespCivil",
                                    medioambiente_seguro.descripcion as "AseguraMedAmbiente",
                                    medioambiente.numero as "PolizaMedAmbiente"
                                )
                            )
                        from con_activo_seguro
                            inner join hos_seguro_empresa on hos_seguro_empresa.id = con_activo_seguro.id_hos_seguro_empresa
                            left join con_activo_seguro as medioambiente
                                on medioambiente.id_con_activo = con_activo_seguro.id_con_activo
                                and medioambiente.id_con_activo_seguro_tipo = 2
                            left join hos_seguro_empresa  medioambiente_seguro on medioambiente_seguro.id = medioambiente.id_hos_seguro_empresa
                        where
                            con_activo_seguro.id_con_activo_seguro_tipo = 1
                            and current_date between con_activo_seguro.fecha_inicial and con_activo_seguro.fecha_final
                            and con_activo_seguro.id_con_activo = (select id_con_activo from log_planifica where id = _id)
                        order by con_activo_seguro.id asc
                        limit 1
                        ),
                        case when sat_tiporemolque.codigo is not null then
                            xmlelement(
                                name "cartaporte31:Remolques",
                                xmlelement(
                                    name "cartaporte31:Remolque",
                                    xmlattributes(
                                        sat_tiporemolque.codigo as "SubTipoRem",                          -- Tipo de remolque tabla: sat_tiporemolque
                                        remolque.matricula as "Placa"
                                    )
                                )
                            )
                        end
                    )
                ),
                xmlelement(
                    name "cartaporte31:FiguraTransporte",
                    xmlelement(
                        name "cartaporte31:TiposFigura",
                        xmlattributes(
                            sat_figuratransporte.codigo as "TipoFigura",
                            rh_empleado.rfc as "RFCFigura",
                            rh_empleado.licencia as "NumLicencia",
                            trim(rh_empleado.nombre || ' ' || rh_empleado.paterno || ' ' || rh_empleado.materno) as "NombreFigura"
                        )
                    )
                )
            )
		from public.log_planifica
			inner join public.log_planifica_detalle on log_planifica_detalle.id_log_planifica = log_planifica.id
			inner join public.producto_unidad on producto_unidad.id = log_planifica_detalle.id_producto_unidad
            inner join public.sat_claveunidad on sat_claveunidad.id = producto_unidad.id_sat_claveunidad
			inner join public.sat_claveprodservcp on sat_claveprodservcp.id = log_planifica_detalle.id_sat_claveprodservcp

			left join public.sat_tipoembalaje on sat_tipoembalaje.id = log_planifica_detalle.id_sat_tipoembalaje
			left join public.sat_materialpeligroso sat_peligroso_detalle on log_planifica_detalle.id_sat_materialpeligroso = sat_peligroso_detalle.id
			left join public.fin_moneda on fin_moneda.id = log_planifica_detalle.id_fin_moneda
			left join public.log_planifica_detalle_cofepris cofepris
				on cofepris.id_log_planifica_detalle = log_planifica_detalle.id
			left join public.log_planifica_detalle_comercio_exterior comercio_exterior
				on comercio_exterior.id_log_planifica_detalle = log_planifica_detalle.id
			left join public.sat_tipo_materia tipo_materia
				on tipo_materia.id = comercio_exterior.id_sat_tipomateria
				and current_date between tipo_materia.inicial and coalesce(tipo_materia.final, current_date)
			left join public.pais pais_origen_destino
				on pais_origen_destino.id = log_planifica.id_pais_origen_destino
			left join public.sat_cvetransporte via_entrada_salida
				on via_entrada_salida.id = log_planifica.id_sat_cvetransporte
			-- Domicilio Remitente
--			inner join public.cliente_domicilio origen on origen.id = log_planifica.id_cliente_domicilio_origen
			inner join public.colonia remitente_colonia on remitente_colonia.id = log_planifica.id_remitente_colonia
			inner join public.sat_codigopostal remitente_codigopostal on remitente_codigopostal.codigo = log_planifica.remitente_codigopostal
			inner join public.municipio remitente_municipio on remitente_municipio.id = log_planifica.id_remitente_municipio
			inner join public.estado remitente_estado on remitente_estado.id = remitente_municipio.id_estado
			inner join public.pais remitente_pais on remitente_pais.id = remitente_estado.id_pais
			-- Domicilio Destino
			inner join public.colonia destinatario_colonia on destinatario_colonia.id = log_planifica.id_destinatario_colonia
			inner join public.sat_codigopostal destinatario_codigopostal on destinatario_codigopostal.codigo = log_planifica.destinatario_codigopostal
			inner join public.municipio destinatario_municipio on destinatario_municipio.id = log_planifica.id_destinatario_municipio
			inner join public.estado destinatario_estado on destinatario_estado.id = destinatario_municipio.id_estado
			left join public.pais destinatario_pais on destinatario_pais.id = destinatario_estado.id_pais
            ---Catalogo sat
			left join public.con_activo on log_planifica.id_con_activo = con_activo.id
			left join public.sat_tipopermiso on sat_tipopermiso.id = con_activo.id_sat_tipopermiso
			left join public.rh_empleado on rh_empleado.id = log_planifica.id_rh_empleado
			left join public.sat_figuratransporte on sat_figuratransporte.id = log_planifica.id_sat_figuratransporte
			left join public.sat_configautotransporte on sat_configautotransporte.id = con_activo.id_sat_configautotransporte

            left join public.con_activo as remolque on remolque.id = log_planifica.id_con_activo_remolque
            left join public.sat_tiporemolque on sat_tiporemolque.id = remolque.id_sat_tiporemolque

            left join public.sat_registro_istmo as sat_registro_istmo_origen on sat_registro_istmo_origen.id = log_planifica.id_sat_registro_istmo_origen
            left join public.sat_registro_istmo as sat_registro_istmo_destino on sat_registro_istmo_destino.id = log_planifica.id_sat_registro_istmo_destino
		where
			log_planifica.id = _id
		group by
			log_planifica.id,
			fin_moneda.id,
			sat_figuratransporte.id,
			sat_configautotransporte.id,
			sat_tipopermiso.id,
			rh_empleado.id,
			con_activo.id,
			remitente_colonia.id,
			remitente_codigopostal.id,
			remitente_pais.id,
			destinatario_colonia.id,
			destinatario_codigopostal.id,
			destinatario_pais.id,
			sat_tiporemolque.id,
			remolque.id,
			sat_registro_istmo_origen.id,
			sat_registro_istmo_destino.id,
			pais_origen_destino.id,
			via_entrada_salida.id
	);
    --==================================================================================================================
    -- Complemento Carta Porte
    --==================================================================================================================
    raise notice '_Conceptos: %', _Conceptos;
	raise notice '_CartaPorte: %', _CartaPorte;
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
					'http://www.sat.gob.mx/CartaPorte31' as "xmlns:cartaporte31",
					'http://www.w3.org/2001/XMLSchema-instance' as "xmlns:xsi",
					'http://www.sat.gob.mx/cfd/4 http://www.sat.gob.mx/sitio_internet/cfd/4/cfdv40.xsd  http://www.sat.gob.mx/CartaPorte31 http://www.sat.gob.mx/sitio_internet/cfd/CartaPorte/CartaPorte31.xsd' as "xsi:schemaLocation",
					'4.0' as "Version",
					'01' as "Exportacion",
					Documento.prefijo as "Serie",
					Documento.folio as "Folio",
					Documento.codigo as "LugarExpedicion",
					replace(to_char(Documento.fecha - '2 hour'::interval, 'YYYY-MM-DD HH24:MM:SS'), ' ', 'T') as "Fecha",
					'' as "Sello",
					Documento.numero_certificado as "NoCertificado",
					'' as "Certificado",
					0 as "SubTotal",
					'XXX' as "Moneda",
					0 as "Total",
					'T' as "TipoDeComprobante"
				),
				_Relacionados,
				_Emisor,
				_Receptor,
				xmlelement(
					name "cfdi:Conceptos",
					null,
					_Conceptos
				),
				xmlelement(
					name "cfdi:Complemento",
					null,
					_CartaPorte
				)
			)::text
	);
    --==================================================================================================================
    -- Regresamos el resultado de la funcion en formato texto
    --==================================================================================================================
    return sp_hexadecimal_texto(replace(_Comprobante, '<cfdi:Retenciones/>', ''));
END;
$$;

alter function stp_cfdi_carta_porte_xml31(bigint) owner to "SuperUser";

