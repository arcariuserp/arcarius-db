/*
tabla para almacenar el historial de estatus de los documentos de compras, 
con el fin de poder llevar un control de los cambios de estatus y poder generar reportes de los mismos.
*/


create table doc_compra_estatus(
	id_doc_compra_encabezado bigint not null
		constraint fk_id_doc_compra_encabezado
			references doc_compra_encabezado,
	id_doc_estatus bigint default 1 not null
		constraint fk_id_doc_estatus
			references doc_estatus (id),
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado,
	fecha timestamp default now() not null,
	descripcion varchar,
	referencia varchar,
	id bigserial
		primary key,
	id_doc_estatus_causa bigint
		constraint fk_id_doc_estatus_causa
			references doc_estatus_causa (id) match full,
	id_con_poliza_encabezado bigint
		constraint fk_id_con_poliza_encabezado
			references con_poliza_encabezado (id) match full,
	id_fin_movimiento_compra_referencia bigint
		constraint fk_id_fin_movimiento_compra_referencia
			references fin_movimiento_compra_referencia (id)
);


create trigger _tr_doc_compra_estatus_inserta
	after insert
	on doc_compra_estatus
	for each row
	execute procedure _tr_doc_compra_estatus_inserta();


create or replace function _tr_doc_compra_estatus_inserta() returns trigger
	language plpgsql
as $$
DECLARE
	_Funcion text;
	_Mensaje varchar;
	_Usuario varchar;
	_Fecha varchar;
	_Registro record;
	Documento record;
	_FolioNuevo bigint;
	_uuid_total numeric := 0.00;
	_diferencia numeric := 0.00;
	CostoGasto numeric := 0.00;
	CostoProrrateado numeric := 0.00;
	EstatusOrigen bigint;
	DestinoOrigen record;
	MensajeUsoCfdi varchar := '';
	conteo_documentos int := 0;
	importe_maximo numeric := 0.0;
	_folios varchar = '';
	v_funcion_aprobado boolean = true;
	v_documento_origen record;
BEGIN
	--==================================================================================================================
	-- Confirmamos que el tipo de cambio sea mayor a cero
	--==================================================================================================================
	if (select tc_general = 0 from doc_compra_encabezado where doc_compra_encabezado.id = new.id_doc_compra_encabezado) then
		raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">' ||
				'El documento tiene un tipo de cambio Cero' ||
				'<br><font color=#8B0000><b>Comentario:</b></font> Para moneda MXN debe ser 1.0, para otras monedas el Tipo de cambio correspondiente. Confirmar que el tipo de cambio del día este registrado.' ||
				'</span>';
		return false;
	end if;
	--==================================================================================================================
	-- Confirmamos que el tipo de cambio sea mayor a cero
	--==================================================================================================================
	if (
	    coalesce((select id_proveedor = (select valor from cfg_documento where id = 204)
	    from doc_compra_encabezado
	    where id_doc_tipo in(1008,1007) and doc_compra_encabezado.id = new.id_doc_compra_encabezado),
	    false)
	) then
		raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">' ||
				'El documento tiene asignado al proveedor generico' ||
				'<br><font color=#8B0000><b>Comentario:</b></font> Cambiar el proveedor por el correcto' ||
				'</span>';
		return false;
	end if;
	--==================================================================================================================
	-- Bloque de proyectos suspendidos
	--==================================================================================================================
	if (
		coalesce((select
			crm_proyecto.id_doc_estatus
		from doc_compra_encabezado
			left join crm_proyecto on crm_proyecto.id = doc_compra_encabezado.id_crm_proyecto
		where doc_compra_encabezado.id = new.id_doc_compra_encabezado
		), -1) = 25
	) then
		raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">' ||
				'El documento tiene asignado un proyecto <b>Suspendido</b>' ||
				'<br><font color=#8B0000><b>Comentario:</b></font> Confirmar con el area correspondiente.' ||
				'</span>';
		return false;
	end if;
	--==================================================================================================================
	-- Bloque de proveedores suspendidos
	--==================================================================================================================
	if (
		(select
			proveedor.id_proveedor_estatus
		from doc_compra_encabezado
			inner join proveedor on proveedor.id = doc_compra_encabezado.id_proveedor
		where doc_compra_encabezado.id = new.id_doc_compra_encabezado
		) = 2
	) then
		raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">' ||
				'El proveedor esta <b>Suspendido</b>' ||
				'<br><font color=#8B0000><b>Comentario:</b></font> Confirmar con el area de compras.' ||
				'</span>';
		return false;
	end if;
	--==================================================================================================================
	-- Bloque de proveedores en diferentes niveles
	--==================================================================================================================
	if (
		(select
			proveedor.id_proveedor_nivel
		from doc_compra_encabezado
			inner join proveedor on proveedor.id = doc_compra_encabezado.id_proveedor
		where doc_compra_encabezado.id = new.id_doc_compra_encabezado
		) = 3
	) then
		raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">' ||
				'El proveedor tienen un <b>Nivel No Confiable</b>' ||
				'<br><font color=#8B0000><b>Comentario:</b></font> Confirmar con el area de compras.' ||
				'</span>';
		return false;
	end if;
	--==================================================================================================================
	-- Obtenemos datos generales del documento
	--==================================================================================================================
	select
		doc_compra_encabezado.id,
		doc_compra_encabezado.id_doc_tipo,
		doc_compra_encabezado.fecha,
		doc_tipo.prefijo || lpad(doc_compra_encabezado.folio::varchar, 7, '0') as folio,
		doc_compra_encabezado.id_doc_tipo in (
            select array_a_registro::bigint
            from array_a_registro(cast('{' || (select cadena from cfg_documento where id = 243) || '}' as varchar[]))
        ) as cxp_documento,
		new.id_doc_estatus in(
		    select array_a_registro::bigint
		    from array_a_registro(cast('{' || (select cadena from cfg_documento where id = 271) || '}' as varchar[]))
		) as cxp_auxiliar,
		--sp_doc_compra_encabezado_total_select(doc_compra_encabezado.id) as saldo,
		case when doc_compra_encabezado.id_fin_moneda = 101 then
		    sp_doc_compra_encabezado_total_select(doc_compra_encabezado.id)
		else
		    sp_doc_compra_encabezado_total_select(doc_compra_encabezado.id) * stp_fin_tipocambio(current_date, 147)
		end as saldo,
		proveedor.bloqueo_documento,
		doc_compra_encabezado.id_proveedor
	from doc_compra_encabezado
	    inner join doc_tipo on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
	    inner join proveedor on proveedor.id = doc_compra_encabezado.id_proveedor
	where
	    doc_compra_encabezado.id = new.id_doc_compra_encabezado
	into Documento;
	--==================================================================================================================
	-- Confirmamos bloqueo de proveedor por falta de documentación dentro de listado de verificacion o checklist
	--==================================================================================================================
	select count(proveedor_checklist_componente.id)
    from proveedor_checklist_componente
        left join proveedor_checklist
            on proveedor_checklist.id_proveedor_checklist_componente = proveedor_checklist_componente.id
            and proveedor_checklist.id_proveedor = Documento.id_proveedor
    where
        proveedor_checklist_componente.obligatorio = true
        and proveedor_checklist.id is null
    into conteo_documentos;

	if (Documento.bloqueo_documento and conteo_documentos > 0) then
		raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">' ||
				'Proveedor no tiene Expediente Electronico completo' ||
				'<br><font color=#8B0000><b>Verificar documentacion y cumplimiento de listas de verificación en Catalogo de Proveedor, pestaña de Documentos</b></font>' ||
				'</span>';
		return false;
	end if;
	--==================================================================================================================
	-- Validamos si el documento esta "Cancelado" ya no puede ser Modificado
	--==================================================================================================================
	if (
		select
			count(doc_compra_estatus.id)
		from doc_compra_estatus
			inner join doc_compra_encabezado on doc_compra_encabezado.id = doc_compra_estatus.id_doc_compra_encabezado
		where
			doc_compra_estatus.id_doc_estatus = 3
			and doc_compra_encabezado.id = new.id_doc_compra_encabezado
	) > 1 then
		raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">' ||
				'El documento ya tiene asignado el Estatus de <b>Cancelado</b>' ||
				'<br><font color=#8B0000><b>Comentario:</b></font>El documento ya cancelado ya no puede ser Utilizado.' ||
				'</span>';
		return false;
	end if;
	--==================================================================================================================
	-- Validamos si podemos repetir el estatus por asignar
	--==================================================================================================================
	if (
		select
			sum(case when doc_estatus_tipo.repetir then
				0
			else
				 1
			end)
		from doc_compra_estatus
			inner join doc_compra_encabezado on doc_compra_encabezado.id = doc_compra_estatus.id_doc_compra_encabezado
			inner join doc_estatus_tipo
				on doc_estatus_tipo.id_doc_tipo = doc_compra_encabezado.id_doc_tipo
				and doc_estatus_tipo.id_doc_estatus = new.id_doc_estatus
				and doc_estatus_tipo.id_doc_estatus = doc_compra_estatus.id_doc_estatus
		where
			doc_compra_encabezado.id = new.id_doc_compra_encabezado
	) > 1 then
		RAISE EXCEPTION SQLSTATE 'E0002'
            USING
                message = format(
                    '<p style="font-size: 12px; font-weight:bold">El documento "%s" ya tiene asignado este estatus "%s" dentro de su historial</p>',
                    Documento.folio,
                    (select descripcion from doc_estatus where id = new.id_doc_estatus)
                ),
                detail = 'Confirma con el Administrador la configuracion de Movimientos.',
                hint   = 'Configuración de repetir estatus.';
	end if;
	-- =================================================================================================================
    -- Validamos el Uso del CFDI del comprobante Fiscal
    -- =================================================================================================================
    if (
		select
			count(doc_compra_encabezado.id)
		from doc_compra_encabezado
			left join sat_usocfdi on sat_usocfdi.id = doc_compra_encabezado.id_sat_usocfdi
		where
			doc_compra_encabezado.id = new.id_doc_compra_encabezado
			and length(doc_compra_encabezado.uuid) > 5
			and sat_usocfdi.compra = false
	) > 0 then
		MensajeUsoCfdi :=(
			select
				string_agg(doc_compra_encabezado.uuid || ' ' || sat_usocfdi.descripcion, '<br />')
				from doc_compra_encabezado
				left join sat_usocfdi on sat_usocfdi.id = doc_compra_encabezado.id_sat_usocfdi
			where
				doc_compra_encabezado.id = new.id_doc_compra_encabezado
				and length(doc_compra_encabezado.uuid) > 5
				and sat_usocfdi.compra = false
		);
		raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">'
				|| 'El Uso de CFDi no esta permitido para Compras'
				|| '<br />'
				|| '<p><b>Detalle de Comprobantes Incorrectos</b></p>'
				|| '<br />' || MensajeUsoCfdi
				|| '<br />'
				|| '<br><font color=#8B0000><b>Posibles solucion:</b></font> Solicitar a proveedor refacturar o Cargar en modulo de Gastos'
				|| '</span>';
		return false;
    end if;
    -- =================================================================================================================
    -- Solo aplica si el cambio no es una cancelación
    -- Validamos que la diferencia entre el documento y el total del XML sea minima, siempre y cuando se tenga XML.
    -- =================================================================================================================
    if new.id_doc_estatus not in(3) then
		_uuid_total :=(select uuid_total from doc_compra_encabezado where id = new.id_doc_compra_encabezado);
		if _uuid_total > 0 then
			_diferencia :=(select cadena from cfg_documento where id = 350)::numeric;
			if abs(sp_doc_compra_encabezado_total_select(new.id_doc_compra_encabezado) - _uuid_total) > _diferencia then
				raise exception SQLSTATE 'E0002' using
					message = '<span style="font-size:14px">' ||
						'La diferencia entre el total de la compra y el total del XML, son considerables' ||
						'<br><font color=#8B0000><b>Posibles solucion:</b></font> Deberas ajustar tu documento o solicitar refacturación por parte del proveedor.' ||
						'</span>';
				return false;
			end if;
		end if;
    end if;
    -- =================================================================================================================
    -- Verificamos si existen Gastos Relacionados, de ser asi asignamos el importe prorrateado al detalle de la compra
    -- =================================================================================================================
    if coalesce(
    	(select prorrateo from doc_estatus_tipo
    	where
    		id_doc_tipo = Documento.id_doc_tipo
    		and id_doc_estatus = new.id_doc_estatus )
    , false) then
		CostoGasto := (
			select
				sp_con_gasto_encabezado_subtotal(id)
			from con_gasto_encabezado
			where id_doc_compra_encabezado = new.id_doc_compra_encabezado
		);
		CostoGasto := coalesce(CostoGasto, 0.00);
		if CostoGasto > 0.00 then
			CostoProrrateado := round( CostoGasto / sp_doc_compra_encabezado_select_subtotal(new.id_doc_compra_encabezado), 5 );
			update doc_compra_detalle set gasto_ml = CostoProrrateado where id_doc_compra_encabezado = new.id_doc_compra_encabezado;
		end if;
	end if;
	-- =================================================================================================================
	-- Ponemos el documento en el estatus que ingreso
	-- Ajustamos el folio del documento con respecto a configuracion de cambio de estatus
	-- =================================================================================================================
	-- 2026-04-15
	-- Observacion: Se mejora funcionalidad y se retira asignacion de folio por estatus, ya que se tiene la necesidad
	-- de colocar folios en diferentes cambios de estatus.
	-- =================================================================================================================
    if Documento.folio is null then
        update doc_compra_encabezado set
            id_doc_estatus = new.id_doc_estatus,
            folio = doc_tipo.folio
        from doc_tipo
        where
            doc_tipo.id = doc_compra_encabezado.id_doc_tipo
            and doc_compra_encabezado.id = new.id_doc_compra_encabezado;
        update doc_tipo set folio = folio + 1 where id = Documento.id_doc_tipo;
    else
        update doc_compra_encabezado set id_doc_estatus = new.id_doc_estatus where id = new.id_doc_compra_encabezado;
    end if;
    --==================================================================================================================
	-- Iniciamos el registro auxiliar del documento de compra
	--==================================================================================================================
	if Documento.cxp_documento and Documento.cxp_auxiliar then
        insert into fin_compra_auxiliar(id_doc_compra_encabezado, id_fin_movimiento_encabezado, fecha, saldo)
        values (Documento.id, null, Documento.fecha::date, Documento.saldo);
	end if;
	--==============================================================================================================
    -- Si el importe del documento es mayor al importe maximo permitido
    --==============================================================================================================
    select
        rh_empleado_org_mensaje.importe_maximo
    from rh_empleado_org_mensaje
        inner join rh_empleado on rh_empleado.id = rh_empleado_org_mensaje.id_rh_empleado
    where
        rh_empleado_org_mensaje.id_doc_tipo = Documento.id_doc_tipo
        and rh_empleado_org_mensaje.id_doc_estatus = new.id_doc_estatus
        and rh_empleado_org_mensaje.id_rh_empleado = new.id_rh_empleado
    into importe_maximo;
    if coalesce(importe_maximo, 0) > 0 and Documento.saldo > coalesce(importe_maximo, 0) then
        raise exception SQLSTATE 'E0002' using
        message = '<span style="font-size:14px">' ||
            'Documento tiene un total superior al permitido para cambiar estatus<br/>' ||
            'Importe Maximo: ' || coalesce(importe_maximo, 0) || '<br/>' ||
            'Importe Documento:' || Documento.saldo || '<br/>' ||
            '<br><font color=#8B0000><b>Comentario:</b></font> Debe ser autorizado por otro usuario.' ||
            '</span>';
    end if;
	--==================================================================================================================
	-- Si tenemos usuario por avisar
	--==================================================================================================================
	for _Registro in
		select
		    rh_empleado_org_mensaje.id_rh_empleado,
		    rh_empleado_org_mensaje.importe_minimo,
		    rh_empleado_org_mensaje.importe_maximo,
		    rh_empleado_org_mensaje.correo,
		    rh_empleado_org_mensaje.mensaje,
		    rh_empleado_org_mensaje.funcion
		from rh_empleado_org_mensaje
		    inner join rh_empleado
		        on rh_empleado.id = rh_empleado_org_mensaje.id_rh_empleado
		        and rh_empleado.id_rh_estatus = 1
		where
		    (rh_empleado_org_mensaje.mensaje = true or rh_empleado_org_mensaje.correo = true)
			and rh_empleado_org_mensaje.id_doc_tipo = Documento.id_doc_tipo
			and rh_empleado_org_mensaje.id_doc_estatus = new.id_doc_estatus
	loop
        --==============================================================================================================
		_Usuario := (select nombre || ' ' || paterno || ' ' || materno from rh_empleado where id = new.id_rh_empleado);
		_Fecha := (select to_char(new.fecha, 'DD-MM-YYYY HH24:MI'));
		--==============================================================================================================
		-- Creamos el mensaje
		-- Si existe un importe maximo y este es menor o igual al saldo del documento se envia el mensaje
		--==============================================================================================================
		if _Registro.funcion is not null then
		    execute (replace(_Registro.funcion, '${id}', new.id_doc_compra_encabezado::varchar)) into v_funcion_aprobado;
		end if;
		if coalesce(_Registro.importe_maximo, 0) = 0 and v_funcion_aprobado then
		    _Mensaje := (
                select
                    'El documento ' || (doc_tipo.prefijo || lpad(coalesce(doc_compra_encabezado.folio, 0)::varchar, 7, '0')) ||
                    ' cambio a estatus "' || doc_estatus.descripcion || '"'
                from doc_compra_encabezado
                    inner join doc_tipo on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
                    inner join doc_estatus on doc_estatus.id = doc_compra_encabezado.id_doc_estatus
                where doc_compra_encabezado.id = new.id_doc_compra_encabezado
            );
            insert into org_mensaje(
                descripcion, id_rh_empleado, id_org_mensaje_estatus, id2, formulario, id_rh_empleado_origen,
                correo, id_doc_compra_encabezado
            )
            values(
                _Mensaje || ' por ' || _Usuario,
                _Registro.id_rh_empleado,
                case when _Registro.mensaje then 1 else 2 end,          -- Si no tenemos registrado mensaje lo marcamos como leido, pero el registro es necesario para el correo
                new.id_doc_compra_encabezado,
                case when (select valor from cfg_documento where id = 203) = Documento.id_doc_tipo then 'frmRequisicion' else 'frmCompras' end,
                new.id_rh_empleado,
                _Registro.correo,
                new.id_doc_compra_encabezado
            );
        else
            --==========================================================================================================
            -- Notificacion al usuario que tenga un importe maximo, al cual debemos enviar mensaje con base en su limite
            --==========================================================================================================
            if Documento.saldo between _Registro.importe_minimo and _Registro.importe_maximo and v_funcion_aprobado then
                _Mensaje := (
                    select
                        'El documento ' || (doc_tipo.prefijo || lpad(coalesce(doc_compra_encabezado.folio, 0)::varchar, 7, '0')) ||
                        ' cambio a estatus "' || doc_estatus.descripcion || '"'
                    from doc_compra_encabezado
                        inner join doc_tipo on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
                        inner join doc_estatus on doc_estatus.id = doc_compra_encabezado.id_doc_estatus
                    where doc_compra_encabezado.id = new.id_doc_compra_encabezado
                );
                insert into org_mensaje(
                    descripcion, id_rh_empleado, id_org_mensaje_estatus, id2, formulario, id_rh_empleado_origen,
                    correo, id_doc_compra_encabezado
                )
                values(
                    _Mensaje || ' por ' || _Usuario,
                    _Registro.id_rh_empleado,
                    case when _Registro.mensaje then 1 else 2 end,          -- Si no tenemos registrado mensaje lo marcamos como leido, pero el registro es necesario para el correo
                    new.id_doc_compra_encabezado,
                    case when (select valor from cfg_documento where id = 203) = Documento.id_doc_tipo then 'frmRequisicion' else 'frmCompras' end,
                    new.id_rh_empleado,
                    _Registro.correo,
                    new.id_doc_compra_encabezado
                );
            end if;
        end if;
	end loop;
    --==================================================================================================================
    -- Cuando recibimos mercancia debemos notificar al usuario que la solicito por medio de requisición
    -- las notificaciones solo se generan cuando un documento sea RECIBIDO
    --==================================================================================================================
    if new.id_doc_estatus = 28 then
        perform (select compra.get_informacion_recepcion_mp(1, new.id_doc_compra_encabezado));
    end if;
	-- =========================================================================================================
	-- Creamos el mensaje para los estatus de cancelada o rechazada
	-- =========================================================================================================
	-- Nombre: Jose Angeles
	-- Fecha: 2026-06-13
	-- Observaciones: Se retira este fragmento ya que se configura desde "Configuracion de Movimientos"
	/*
	if new.id_doc_estatus in(3, 29) then
		_Usuario := (select nombre || ' ' || paterno || ' ' || materno from rh_empleado where id = new.id_rh_empleado);
		_Fecha := (select to_char(new.fecha, 'DD-MM-YYYY HH24:MI'));
		_Mensaje := (
			select (doc_tipo.prefijo || lpad(doc_compra_encabezado.folio::varchar, 5, '0')) || ' ' || doc_estatus.descripcion
			from doc_compra_encabezado
				inner join doc_tipo on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
				inner join doc_estatus on doc_estatus.id = doc_compra_encabezado.id_doc_estatus
			where doc_compra_encabezado.id = new.id_doc_compra_encabezado
		);
		insert into org_mensaje(descripcion, id_rh_empleado, id_org_mensaje_estatus, id2, formulario, id_rh_empleado_origen)
		values(
			'Documento ' || _Mensaje || ' por ' || _Usuario || '[' || _Fecha || ']',
			( select id_rh_empleado from doc_compra_encabezado where id = new.id_doc_compra_encabezado),
			1,
			new.id_doc_compra_encabezado,
			case when (select valor from cfg_documento where id = 203) = Documento.id_doc_tipo then 'frmRequisicion' else 'frmCompras' end,
			new.id_rh_empleado);
	end if;
	*/
	--==================================================================================================================
	-- Cuando se cancela un documento se liberan las relaciones que existen con otros documentos, esto es funcional para
	-- poder utilizar o modificar las partidas originales del documento cancelado, ya que al existir relaciones no se
	-- puede ajustar o eliminar las partidas originales
	--==================================================================================================================
	if new.id_doc_estatus in(3) then
	    select
	        string_agg(distinct doc_tipo.prefijo || lpad(doc_compra_encabezado.folio::varchar, 7, '0'), ' ')
	    from doc_compra_detalle_relacion
	        inner join doc_compra_detalle on doc_compra_detalle.id = doc_compra_detalle_relacion.id_doc_compra_detalle_destino
	        inner join doc_compra_encabezado on doc_compra_encabezado.id = doc_compra_detalle.id_doc_compra_encabezado
	        inner join doc_tipo on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
	    where
	        doc_compra_detalle_relacion.id_doc_compra_detalle_origen in(
	            select doc_compra_detalle.id
	            from doc_compra_detalle
	            where doc_compra_detalle.id_doc_compra_encabezado = new.id_doc_compra_encabezado
	        )
	    into _folios;
	    if (length(coalesce(_folios, '')) > 0 ) then
            raise exception SQLSTATE 'E0005' using
                message = '<span style="font-size:14px">'
                    || 'Este documento forma parte de otros documentos: ' || _folios || ', y no puede cancelarse.'
                    || '<br><font color=#8B0000><b>Posibles causas:</b></font> Existen relaciones o trazabilidad.'
                    '</span>';
        end if;
        --==============================================================================================================
        -- Eliminamos las relaciones a nivel detalle para poder reutilizar las partidas
        --==============================================================================================================
        delete from doc_compra_detalle_relacion
        where
	        id_doc_compra_detalle_destino in(
	            select id from doc_compra_detalle where id_doc_compra_encabezado = new.id_doc_compra_encabezado
	        );
	    update doc_compra_detalle set id_doc_compra_detalle = null where id_doc_compra_encabezado = new.id_doc_compra_encabezado;
	    --==============================================================================================================
	    -- Regresamos el documento origen al estatus anterior, siempre y cuando este documento tenga el estatus 4 = CONVERTIDA
        --==============================================================================================================
        for v_documento_origen in
            select
                doc_relacion.id_doc_compra_encabezado_origen,
                doc_compra_encabezado.id_doc_estatus = 4 as convertida
            from doc_relacion
                inner join doc_compra_encabezado on doc_compra_encabezado.id = id_doc_compra_encabezado_origen
            where id_doc_compra_encabezado_destino = new.id_doc_compra_encabezado
        loop
            if (v_documento_origen.convertida) then
                --======================================================================================================
                -- Buscamos el ultimo estatus asignado antes de CONVERTIDA y lo volvemos a asigar
                -- Con cuidado aqui porque se puede provocar una recursividad
                --======================================================================================================
                insert into doc_compra_estatus(id_doc_compra_encabezado, id_doc_estatus, id_rh_empleado, fecha, descripcion)
                values(
                    v_documento_origen.id_doc_compra_encabezado_origen,
                    (
                        select id_doc_estatus
                        from doc_compra_estatus
                        where
                            id_doc_compra_encabezado = v_documento_origen.id_doc_compra_encabezado_origen
                            and id_doc_estatus not in(4)
                        order by id desc limit 1
                    ),
                    new.id_rh_empleado,
                    now(),
                    'Por cancelacion regresa de estatus'
                );
            end if;
        end loop;
        --==============================================================================================================
        -- Retiramos relaciones de SPP contra entradas de compra que corresponden con anticipos
        --==============================================================================================================
        delete from doc_compra_anticipo_spp where id_doc_compra_encabezado = new.id_doc_compra_encabezado;
    end if;
	--==================================================================================================================
	-- Ajustamos los costos de los productos
	-- El costo unitario del producto se basa en la cantidad de la equivalencia equivalencia configurada y asiganda
	-- La Equivalencia se guarda en el detalle de la compra al momento de hacer la captura con base en los datos
	-- existentes en el catalogo de productos en dicho momento.
	--==================================================================================================================
	if coalesce(
    	(select ajusta_costo from doc_estatus_tipo
    	where
    		id_doc_tipo = Documento.id_doc_tipo
    		and id_doc_estatus = new.id_doc_estatus )
    , false) then
		update inv_producto
		set
		    costo = doc_compra_detalle.precio / coalesce(producto_unidad_equivale_detalle.cantidad_equivale, 1),
		    id_fin_moneda = doc_compra_detalle.id_fin_moneda
		from doc_compra_detalle
		    left join producto_unidad_equivale_detalle on producto_unidad_equivale_detalle.id = doc_compra_detalle.id_producto_unidad_equivale_detalle
		where
			doc_compra_detalle.id_inv_producto = inv_producto.id
			and doc_compra_detalle.id_doc_compra_encabezado = new.id_doc_compra_encabezado
			and costo < (doc_compra_detalle.precio / coalesce(producto_unidad_equivale_detalle.cantidad_equivale, 1));
	end if;
	-- =================================================================================================================
	-- Si tenemos que contabilizar
	-- =================================================================================================================
	perform (select co_poliza_compra(new.id_doc_compra_encabezado, new.id_doc_estatus));
	-- =================================================================================================================
	-- Si tenemos estatus de origen asignamos el estatus a su documento
	-- =================================================================================================================
	EstatusOrigen := (
		select id_doc_estatus_origen
		from doc_estatus_tipo
		where
			doc_estatus_tipo.id_doc_tipo = Documento.id_doc_tipo
			and doc_estatus_tipo.id_doc_estatus = new.id_doc_estatus
	);
	if coalesce(EstatusOrigen, -1) > 0 then
		select
			into DestinoOrigen
			id_doc_venta_encabezado_origen,
			id_doc_compra_encabezado_origen,
			id_fin_movimiento_encabezado_origen,
			id_con_gasto_encabezado_origen
		from doc_relacion where id_doc_compra_encabezado_destino = new.id_doc_compra_encabezado;
		if (DestinoOrigen.id_doc_venta_encabezado_origen is not null) then
			insert into doc_venta_estatus(id_doc_venta_encabezado, id_doc_estatus, id_rh_empleado, fecha, descripcion)
			values(
				DestinoOrigen.id_doc_venta_encabezado_origen,
				EstatusOrigen,
				new.id_rh_empleado,
				now(),
				'Asignado por Arcarius ERP'
			);
		end if;
		if (DestinoOrigen.id_doc_compra_encabezado_origen is not null) then
			insert into doc_compra_estatus(id_doc_compra_encabezado, id_doc_estatus, id_rh_empleado, fecha, descripcion)
			values(
				DestinoOrigen.id_doc_compra_encabezado_origen,
				EstatusOrigen,
				new.id_rh_empleado,
				now(),
				'Asignado por Arcarius ERP'
			);
		end if;
		if (DestinoOrigen.id_fin_movimiento_encabezado_origen is not null) then
			insert into fin_movimiento_estatus(id_fin_movimiento_encabezado, id_doc_estatus, id_rh_empleado, fecha, descripcion)
			values(
				DestinoOrigen.id_fin_movimiento_encabezado_origen,
				EstatusOrigen,
				new.id_rh_empleado,
				now(),
				'Asignado por Arcarius ERP'
			);
		end if;
		if (DestinoOrigen.id_con_gasto_encabezado_origen is not null) then
			insert into con_gasto_estatus(id_con_gasto_encabezado, id_doc_estatus, id_rh_empleado, fecha, descripcion)
			values(
				DestinoOrigen.id_con_gasto_encabezado_origen,
				EstatusOrigen,
				new.id_rh_empleado,
				now(),
				'Asignado por Arcarius ERP'
			);
		end if;
	end if;
	--==================================================================================================================
	-- Nombre: Elizandro Carballo
	-- Fecha:  2021-10-10
	-- Observaciones: Hacemos el cambio de estatus a estatus = 5 que es pagado al gasto para los gastos relacionados
	--==================================================================================================================
    if new.id_doc_estatus = 24 and Documento.id_doc_tipo = 1112 then
    	insert into con_gasto_detalle_estatus ( id_con_gasto_detalle, id_doc_estatus, id_rh_empleado, referencia)
        select
               id,
               5,
               new.id_rh_empleado,
               'Desde solicitud de pago empleado'
    	from con_gasto_detalle
    	where
    	      con_gasto_detalle.id_con_gasto_encabezado in (
    	          select
    	                 doc_compra_gasto.id_con_gasto_encabezado
    	         from doc_compra_gasto
    	         where
    	               id_doc_compra_encabezado = new.id_doc_compra_encabezado
            );
	end if;
	--==================================================================================================================
	-- Nombre: Elizandro Carballo
	-- Fecha:  2021-10-10
	-- Observaciones: Si la solicitud es cancelada regresamos los Gastos al su ultimo estatus
	-- 3, 29 = Cancelada o Rechazado
	--==================================================================================================================
     if new.id_doc_estatus in(3,39) and Documento.id_doc_tipo = 1112 then
    	insert into con_gasto_detalle_estatus(id_con_gasto_detalle, id_doc_estatus, id_rh_empleado, referencia)
    	select
			id,
			(select id_doc_estatus from con_gasto_estatus
			where
				id_con_gasto_encabezado = con_gasto_detalle.id_con_gasto_encabezado
				and id_doc_estatus not in (5) order by id desc limit 1
			),
			new.id_rh_empleado,
			'Desde solicitud de pago empleado'
    	from con_gasto_detalle
    	where
    	      con_gasto_detalle.id_con_gasto_encabezado in (
    	          select
    	                 doc_compra_gasto.id_con_gasto_encabezado
    	         from doc_compra_gasto
    	         where
    	               id_doc_compra_encabezado = new.id_doc_compra_encabezado
            );
	end if;
	-- =================================================================================================================
	-- Programacion de pagos para el documento
	-- Recorre la fecha dependiendo del dia de pago de la semana
	-- Si los dias de credito son Zero o la configuración es Zero, la fecha de pago es la actual
	-- =================================================================================================================
	update doc_compra_encabezado
	set fecha_pago =
		case when dias = 0 or (select valor from cfg_documento where id = 259) = 0 then
			current_date
		else
			(current_date + (dias || ' days')::interval)::date
			+ (( (select 7 + valor from cfg_documento where id = 259)::int
			- extract(dow from (current_date + (dias || ' days')::interval)::date)::int) % 7)
		end
	where id = new.id_doc_compra_encabezado;
	-- =================================================================================================================
	-- Si tenemos funcion registrada
	-- =================================================================================================================
	_Funcion := (select funcion from doc_estatus where id = new.id_doc_estatus);
	if _Funcion <> '' then
		_Funcion  := replace(_Funcion, '@id_rh_empleado', new.id_rh_empleado::VARCHAR);
		_Funcion  := replace(_Funcion, '@id_estatus', new.id::VARCHAR);
		_Funcion  := replace(_Funcion, '@id', new.id_doc_compra_encabezado::VARCHAR);
		raise notice 'select %', _Funcion;
		EXECUTE 'select ' || _Funcion;
	end if;
	-- =================================================================================================================
	-- Si tenemos funcion por tipo registrada
	-- =================================================================================================================
	_Funcion := (select funcion from doc_estatus_tipo where id_doc_estatus = new.id_doc_estatus and id_doc_tipo = Documento.id_doc_tipo);
	if _Funcion <> '' then
		_Funcion  := replace(_Funcion, '@id_rh_empleado', new.id_rh_empleado::VARCHAR);
		_Funcion  := replace(_Funcion, '@id_estatus', new.id::VARCHAR);
		_Funcion  := replace(_Funcion, '@id', new.id_doc_compra_encabezado::VARCHAR);
		raise notice 'select %', _Funcion;
		EXECUTE 'select ' || _Funcion;
	end if;
        RETURN NEW;
    END;
$$;