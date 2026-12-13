/*
funcion para carga de documentos de compra pendientes de entregar
*/

create or replace function stp_compra_listado_seguimiento(p_id_rh_empleado bigint, p_referencia character varying, p_historico boolean)
returns TABLE(
    id bigint, id_spp bigint, "Proveedor" character varying, "Empleado" character varying, "Fecha" date,
    "Fecha Entrega" date, "Dias" character varying, "Folio [F]" character varying,
    "Proyecto [P]" varchar, "Centro Costo [CC]" varchar,
    "Referencia [R]" character varying, "Estatus" character varying, "SPP" varchar, "SPP Importe" numeric,
    "Moneda" character varying,
    "Total" numeric, "Saldo" numeric, "Comentario [C]"  text
)
	language plpgsql
as $$
DECLARE
    v_tipo_busqueda varchar;
    v_valor_busqueda varchar;
BEGIN
    --==================================================================================================================
     -- Normalizamos referencia
     --==================================================================================================================
    p_referencia := trim(coalesce(p_referencia, ''));
    --==================================================================================================================
    -- Detecta formato especial, por ejemplo: F:123, P:proveedor, O:observacion
    --==================================================================================================================
    IF position(':' IN p_referencia) > 0 THEN
        v_tipo_busqueda := upper(trim(split_part(p_referencia, ':', 1)));
        v_valor_busqueda := trim(substr(p_referencia, position(':' IN p_referencia) + 1));
    ELSE
        v_tipo_busqueda := 'GENERAL';
        v_valor_busqueda := p_referencia;
    END IF;
    --==================================================================================================================
    RETURN QUERY
	select
		tempo.id,
		tempo.id_spp,
		tempo.proveedores,
		tempo.empleado,
		tempo.fecha,
		tempo.fecha_entrega,
		tempo.dias,
		tempo.folios,
		tempo.proyecto,
		tempo.centrocosto,

		tempo.referencia,
		tempo.estatus,
		tempo.spp_folio,
		tempo.spp_importe,
		tempo.moneda,
		tempo.total,
		tempo.total - coalesce(tempo.spp_importe, 0) as saldo,
		tempo.comentario
	from (
		select
			doc_compra_encabezado.id,
			doc_compra_encabezado.id_con_poliza_encabezado,
			doc_compra_encabezado.id_proveedor,
			(proveedor.nombre || ' ' || proveedor.paterno || ' ' || proveedor.materno)::varchar as proveedores,
			doc_compra_encabezado.fecha::date as fecha,
			doc_compra_encabezado.fecha_entrega as fecha_entrega,
			case
				when (coalesce(doc_compra_encabezado.fecha_entrega, current_date) - current_date) between 0 and 9 then
					'{nodo_verde}' || (coalesce(doc_compra_encabezado.fecha_entrega, current_date) - current_date)
				when (coalesce(doc_compra_encabezado.fecha_entrega, current_date) - current_date) > 10 then
					'{nodo_azul}' || (coalesce(doc_compra_encabezado.fecha_entrega, current_date) - current_date)
				when (coalesce(doc_compra_encabezado.fecha_entrega, current_date) - current_date) < 0 then
					'{nodo_rojo}' || (coalesce(doc_compra_encabezado.fecha_entrega, current_date) - current_date)
				else
					'' || (coalesce(doc_compra_encabezado.fecha_entrega, current_date) - current_date)
			end::varchar dias,
			(doc_tipo.prefijo || lpad(doc_compra_encabezado.folio::varchar, 7, '0'))::varchar as folios,
			(doc_estatus.descripcion || '|' || doc_estatus.color || '|' || public._fn_color_contraste(coalesce(doc_estatus.color, '#9e9e9e')))::varchar as estatus,
			doc_compra_encabezado.referencia,
			doc_compra_encabezado.id_doc_estatus,
			trim(rh_empleado.nombre || ' ' || rh_empleado.paterno || ' ' || rh_empleado.materno)::varchar as empleado,
			sp_doc_compra_encabezado_total_select(doc_compra_encabezado.id) as total,
			fin_moneda.simbolo2 as moneda,
			spp.id as id_spp,
			spp.folio as spp_folio,
			spp.importe as spp_importe,
            coalesce(comentarios.comentario, '') as comentario,
            coalesce('[' || crm_proyecto.codigo || '] ' || crm_proyecto.descripcion, '')::varchar as proyecto,
            coalesce(cc_lista.descripcion, '') as centrocosto
		from doc_compra_encabezado
			inner join fin_moneda on fin_moneda.id = doc_compra_encabezado.id_fin_moneda
			inner join doc_tipo on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
			inner join proveedor on proveedor.id = doc_compra_encabezado.id_proveedor
			inner join doc_estatus on doc_estatus.id = doc_compra_encabezado.id_doc_estatus
			left join rh_empleado on rh_empleado.id = doc_compra_encabezado.id_rh_empleado
			left join crm_proyecto on crm_proyecto.id = doc_compra_encabezado.id_crm_proyecto
			left join cc_lista on cc_lista.id = doc_compra_encabezado.id_cc_lista
			left join lateral (
			    select
			        solicitud_pago.id,
                    (doc_tipo.prefijo || lpad(solicitud_pago.folio::varchar, 7, '0'))::varchar as folio,
                    sp_doc_compra_encabezado_total_select(solicitud_pago.id) as importe
                from doc_compra_encabezado as solicitud_pago
                    inner join doc_tipo on doc_tipo.id = solicitud_pago.id_doc_tipo
                    inner join doc_relacion
                        on doc_relacion.id_doc_compra_encabezado_destino = solicitud_pago.id
                        and doc_relacion.id_doc_compra_encabezado_origen = doc_compra_encabezado.id
                where
                    solicitud_pago.id_doc_tipo = 1111
                    and solicitud_pago.id_doc_estatus not in(1, 3, 15, 24, 40, 36, 39, 29)
			) as spp on true
			left join lateral (
                select doc_compra_comentario.comentario
                from public.doc_compra_comentario
                where doc_compra_comentario.id_doc_compra_encabezado = doc_compra_encabezado.id
                order by doc_compra_comentario.id desc limit 1
            ) as comentarios on true
		where
			case when (select permitido from rh_empleado_privilegio where id_rh_privilegio = 27 and id_rh_empleado = p_id_rh_empleado) then
				doc_compra_encabezado.id_rh_empleado in(select rh_empleado.id from rh_empleado where rh_empleado.id_rh_departamento = (select rh_empleado.id_rh_departamento from rh_empleado where rh_empleado.id = p_id_rh_empleado ))
			else
				case when (select rh_empleado_privilegio.permitido from rh_empleado_privilegio where rh_empleado_privilegio.id_rh_privilegio = 18 and rh_empleado_privilegio.id_rh_empleado = p_id_rh_empleado) then
					doc_compra_encabezado.id_rh_empleado = p_id_rh_empleado
				else
					true
				end
			end
			and doc_compra_encabezado.id_doc_estatus in(
				select id_doc_estatus
				from rh_empleado_doc_estatus_visible
				where
					id_rh_empleado = p_id_rh_empleado
					and id_doc_tipo in(
						select array_a_registro::bigint from array_a_registro(cast('{' || (select cadena::varchar from cfg_documento where cfg_documento.id = 402) || '}' as varchar[]))
					)
			)
			and doc_compra_encabezado.id_doc_tipo in(
				select array_a_registro::bigint from array_a_registro(cast('{' || (select cadena::varchar from cfg_documento where cfg_documento.id = 402) || '}' as varchar[]))
			)
			and case when p_historico then
                doc_compra_encabezado.id_doc_estatus in(4, 24)      -- CONVERTIDA, CERRADO
            else
                doc_compra_encabezado.id_doc_estatus in(
                    select array_a_registro::bigint from array_a_registro(cast('{' || (select cadena::varchar from cfg_documento where cfg_documento.id = 403) || '}' as varchar[]))
                    union all
                    select doc_estatus.id from doc_estatus where doc_estatus.id in(22, 13, 21)
                )
            end
		) as tempo
		left join fin_movimiento_compra_referencia on fin_movimiento_compra_referencia.id_doc_compra_encabezado = tempo.id
	where
	    v_valor_busqueda = ''
	    or (
            v_tipo_busqueda = 'GENERAL'
            AND concat_ws(
                ' ',
                coalesce(tempo.proveedores, ''),
                coalesce(tempo.folios, ''),
                coalesce(tempo.centrocosto, ''),
                coalesce(tempo.proyecto, ''),
                coalesce(tempo.referencia, '')
            ) ILIKE '%' || v_valor_busqueda || '%'
        )
        -- F: búsqueda exclusiva por folio
        OR (
            v_tipo_busqueda IN ('F', 'FOLIO')
            AND tempo.folios ILIKE '%' || v_valor_busqueda || '%'
        )

        -- O: búsqueda exclusiva por Centro Costo
        OR (
            v_tipo_busqueda in('CC', 'Centro' )
            AND tempo.centrocosto ILIKE '%' || v_valor_busqueda || '%'
        )

        -- D: búsqueda por Proyecto
        OR (
            v_tipo_busqueda in('P', 'PROYECTO')
            AND tempo.proyecto ILIKE '%' || v_valor_busqueda || '%'
        )

        -- R: búsqueda por Referencia
        OR (
            v_tipo_busqueda in('R', 'REFERENCIA')
            AND tempo.referencia ILIKE '%' || v_valor_busqueda || '%'
        )

        -- C: búsqueda por comentario
        OR (
            v_tipo_busqueda in('C', 'COMENTARIO')
            AND tempo.comentario ILIKE '%' || v_valor_busqueda || '%'
        )
	order by
		fecha,
		folios;
    END;
$$;