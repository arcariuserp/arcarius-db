/*
    tabla de historial de cambios de estatus de los documentos de venta, para poder llevar un control de los cambios de estatus y poder hacer auditorías.
*/

create table doc_venta_estatus(
    id bigserial
		primary key,
	id_doc_venta_encabezado bigint not null
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado,
	id_doc_estatus bigint default 1 not null
		constraint fk_id_doc_estatus
			references doc_estatus,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado,
	fecha timestamp default now() not null,
	descripcion varchar,
	referencia varchar,
	id_doc_estatus_causa bigint
		constraint fk_id_doc_estatus_causa
			references doc_estatus_causa (id) match full,
	id_con_poliza_encabezado bigint
		constraint fk_id_con_poliza_encabezado
			references con_poliza_encabezado (id) match full,
	id_fin_movimiento_venta_referencia bigint
		constraint fk_id_fin_movimiento_venta_referencia
			references fin_movimiento_venta_referencia (id),
    imagen bytea,       -- Cuando el cambio de estatus requiere una imagen, como por ejemplo una imagen del producto
	firma bytea         -- Cuando el cambio de estatus requiere una firma, como por ejemplo una firma de autorización
);

create trigger _tr_doc_venta_estatus_inserta
	after insert
	on doc_venta_estatus
	for each row
	execute procedure _tr_doc_venta_estatus_inserta();


create or replace function _tr_doc_venta_estatus_inserta() returns trigger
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
	_id_con_poliza_encabezado bigint;
	EstatusOrigen bigint;
	DestinoOrigen record;
	DocumentoAgrupados integer := 0;
	Mensaje varchar := '';
	v_id_doc_venta_origen bigint;
	v_funcion_aprobado boolean = true;
BEGIN
	--==================================================================================================================
	-- Fecha: 2022-02-05
	-- Nombre: Jose Angeles
	-- Descripcion: Retención de IVA en Autotransporte de carga, debe existir información para el traslado del IVA,
	-- y la información de retención de los impuestos únicamente aplicará para el IVA, cuando el receptor del servicio
	-- de traslado de bienes y/o mercancías sea una persona moral, es decir que la clave en el RFC del cliente cuente
	-- con 12 caracteres, sin importar que el servicio de transporte fue prestado por una persona física
	-- (RFC del emisor con 13 caracteres) o una moral (RFC del emisor con 12 caracteres).
	-- Version: 9.10
	--==================================================================================================================
	-- Obtenemos datos generales del documento
	--==================================================================================================================
	select
		doc_venta_encabezado.id,
		doc_venta_encabezado.id_doc_tipo,
		doc_venta_encabezado.folio,
		doc_venta_encabezado.fecha,
		cliente.rfc,
		coalesce(doc_estatus_tipo.validacion, false) validacion,
		doc_venta_encabezado.tc_general,
        doc_tipo.id_doc_tipo_comprobante = 3 as cxc_documento,
        new.id_doc_estatus in (
            select array_a_registro::bigint
            from array_a_registro(cast('{' || (select cadena::varchar from cfg_documento where id = 320) || '}' as varchar[]))
        ) as cxc_auxiliar,
        sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id) as saldo
	from doc_venta_encabezado
	    inner join doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo
		inner join cliente on cliente.id = doc_venta_encabezado.id_cliente
		left join doc_estatus_tipo
			on doc_estatus_tipo.id_doc_tipo = doc_venta_encabezado.id_doc_tipo
			and doc_estatus_tipo.id_doc_estatus = new.id_doc_estatus
	where
		doc_venta_encabezado.id = new.id_doc_venta_encabezado
	into Documento;
	--==================================================================================================================
	-- Confirmamos que el tipo de cambio sea mayor a cero
	--==================================================================================================================
	if (Documento.tc_general = 0) then
		raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">' ||
				'El documento tiene un tipo de cambio Cero' ||
				'<br><font color=#8B0000><b>Comentario:</b></font> Para moneda MXN debe ser 1.0, para otras monedas el Tipo de cambio correspondiente. Confirmar que el tipo de cambio del día este registrado.' ||
				'</span>';
		return false;
	end if;
	--==================================================================================================================
	-- Validamos Retencion de IVA Autotransporte
	-- Solo cuando facturamos a Personas Morales
	-- Solo productos con Codigo 7810* = Servicios Autotransporte que deben tener Retencion
	--==================================================================================================================
	if Documento.validacion and length(Documento.rfc) = 12 then
		with data as(
			select
				row_number() over (order by doc_venta_detalle.id) posicion,
				doc_venta_detalle.id,
				inv_producto.descripcion,
				sat_claveprodserv.id as id_sat_claveprodserv
			from doc_venta_detalle
				inner join inv_producto on inv_producto.id = doc_venta_detalle.id_inv_producto
				left join sat_claveprodserv
					on sat_claveprodserv.id = inv_producto.id_sat_claveprodserv
					and sat_claveprodserv.codigo ilike '7810%'
			where
				doc_venta_detalle.id_doc_venta_encabezado = new.id_doc_venta_encabezado
		)
		select
			into Mensaje
			string_agg('Posicion: ' || posicion || ' ' || descripcion, '<br/>')
		from data
		where
			id_sat_claveprodserv is not null
			and id not in(
				select
					doc_venta_detalle.id
				from doc_venta_detalle
					inner join doc_venta_detalle_impuesto on doc_venta_detalle_impuesto.id_doc_venta_detalle = doc_venta_detalle.id
					inner join doc_impuesto
						on doc_impuesto.id = doc_venta_detalle_impuesto.id_doc_impuesto
						and doc_impuesto.id_doc_impuesto_tipo = 2
						and doc_impuesto.retencion
				where
					doc_venta_detalle.id_doc_venta_encabezado = new.id_doc_venta_encabezado
			);
		if Mensaje <> '' then
			raise exception SQLSTATE 'E0002' using
				message = '<span style="font-size:16px">' ||
					'Revisar Impuestos con base en Retenciones del Servicios de Autotransporte.' ||
					'<br><font color=#8B0000><b>Problema:</b></font><br/>' || Mensaje ||
					'</span>';
		end if;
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
		from doc_venta_estatus
			inner join doc_venta_encabezado on doc_venta_encabezado.id = doc_venta_estatus.id_doc_venta_encabezado
			inner join doc_estatus_tipo
				on doc_estatus_tipo.id_doc_tipo = doc_venta_encabezado.id_doc_tipo
				and doc_estatus_tipo.id_doc_estatus = new.id_doc_estatus
				and doc_estatus_tipo.id_doc_estatus = doc_venta_estatus.id_doc_estatus
		where
			doc_venta_encabezado.id = new.id_doc_venta_encabezado
	) > 1 then
		raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">' ||
				'El documento ya tiene asignado este estatus dentro de su historial' ||
				'<br><font color=#8B0000><b>Solucion:</b></font> Confirma con el Administrador la configuracion de Movimientos.' ||
				'</span>';
		return false;
	end if;
	-- =================================================================================================================
	-- Confirmamos si podemos repetir la asignacion de estatus
	-- =================================================================================================================
	if (
		select count(id) from doc_venta_estatus
		where
			id_doc_venta_encabezado = new.id_doc_venta_encabezado
			and id_doc_estatus = new.id_doc_estatus
		) > 1 and coalesce((select repetir from doc_estatus_tipo where id_doc_tipo = Documento.id_doc_tipo and id_doc_estatus = new.id_doc_estatus), false) = false
	then
		raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:14px">No esta permitido asignar mas de una vez el estatus</span>';
		return false;
	end if;

	-- =================================================================================================================
	-- Revisamos si generamos comisiones de ventas
	-- =================================================================================================================
	if (select case when valor = 1 then true else false end from cfg_documento where id = 333) and new.id_doc_estatus in(5) then
		insert into doc_venta_comision(id_rh_empleado, id_doc_venta_detalle, porcentaje, comision, id_doc_estatus, observaciones, id_inv_producto)
		select
			doc_venta_encabezado.id_rh_empleado,
			doc_venta_detalle.id,
			inv_producto.comision,
			doc_venta_detalle.importe * (inv_producto.comision / 100.0),
			1,
			(select 'FACTURA' || folio from doc_venta_encabezado where id = new.id_doc_venta_encabezado),
			doc_venta_detalle.id_inv_producto
		from doc_venta_detalle
			inner join doc_venta_encabezado on doc_venta_encabezado.id = doc_venta_detalle.id_doc_venta_encabezado
			inner join inv_producto on inv_producto.id = doc_venta_detalle.id_inv_producto
		where
			doc_venta_detalle.id_doc_venta_encabezado = new.id_doc_venta_encabezado
			and inv_producto.id_inv_producto_tipo in(1, 2, 3)
			and inv_producto.comision > 0.00
	union all
		select
			doc_venta_encabezado.id_rh_empleado,
			doc_venta_detalle.id,
			inv_producto.comision,
			sp_precio_cliente(doc_venta_encabezado.id, inv_producto.id) * (inv_producto.comision / 100.0),
			1,
			(select 'FACTURA' || folio from doc_venta_encabezado where id = new.id_doc_venta_encabezado),
			inv_producto.id
		from doc_venta_detalle
			inner join doc_venta_encabezado on doc_venta_encabezado.id = doc_venta_detalle.id_doc_venta_encabezado
			inner join inv_ingrediente_encabezado on componentes = true and inv_ingrediente_encabezado.id_inv_producto = doc_venta_detalle.id_inv_producto
			inner join inv_ingrediente_detalle on inv_ingrediente_detalle.id_inv_ingrediente_encabezado = inv_ingrediente_encabezado.id
			inner join inv_producto on inv_producto.id = inv_ingrediente_detalle.id_inv_producto
		where
			doc_venta_detalle.id_doc_venta_encabezado = (
				select id_doc_venta_referencia from doc_venta_encabezado where id = (
					select id_doc_venta_referencia from doc_venta_encabezado where id in(new.id_doc_venta_encabezado)
				)
			)
			and doc_venta_detalle.aceptado = true
			and inv_producto.id_inv_producto_tipo in(1, 2);
	end if;
	-- =================================================================================================================
	-- Ajustamos el folio del documento con respecto a configuracion de cambio de estatus
	-- =================================================================================================================
	_FolioNuevo := (
	    select folio
		from doc_tipo
		where
			id = Documento.id_doc_tipo
			and id_doc_estatus2 = new.id_doc_estatus
	);
	if _FolioNuevo is not null then
		if Documento.folio is null then
			update doc_venta_encabezado set
				id_doc_estatus = new.id_doc_estatus,
				folio = _FolioNuevo
			where id = new.id_doc_venta_encabezado;
			update doc_tipo set folio = folio + 1 where id = Documento.id_doc_tipo;
		else
			update doc_venta_encabezado set
				id_doc_estatus = new.id_doc_estatus
			where id = new.id_doc_venta_encabezado;
		end if;
	else
		update doc_venta_encabezado set id_doc_estatus = new.id_doc_estatus where id = new.id_doc_venta_encabezado;
	end if;
	--==================================================================================================================
	-- Iniciamos el registro auxiliar del documento de venta
	--==================================================================================================================
	if Documento.cxc_documento and Documento.cxc_auxiliar then
        insert into fin_venta_auxiliar(id_doc_venta_encabezado, id_fin_movimiento_encabezado, fecha, saldo)
        values (Documento.id, null, Documento.fecha::date, Documento.saldo);
	end if;
	--==================================================================================================================
	-- Si estamos cancelando un documento que fue creado desde una agrupacion, los documentos originales se ponen como
	-- convertidos, entonces debemos regresarlos al estatus anterior
	--==================================================================================================================
	DocumentoAgrupados :=(
		select count(id) from doc_venta_encabezado where folio_referencia = new.id_doc_venta_encabezado
	);
	if new.id_doc_estatus = 3 and DocumentoAgrupados > 0 then
		update doc_venta_encabezado set id_doc_estatus = coalesce(
		   (
		   select id_doc_estatus
		   from doc_venta_estatus
		   where id_doc_estatus not in(4,21) and id_doc_venta_encabezado = doc_venta_encabezado.id
		   order by id desc limit 1
		   ), 1)
		where
			id in (
				select id from doc_venta_encabezado where folio_referencia = new.id_doc_venta_encabezado
			);
	end if;
	-- =================================================================================================================
	-- Cuando cancelamos liberamos los adeudos de membresias que posiblemente fueron utilizados en el documento de venta
	-- =================================================================================================================
	if new.id_doc_estatus = 3 then
        update doc_venta_detalle set id_clb_membresia_adeudo = null
        where
            id_doc_venta_encabezado = new.id_doc_venta_encabezado
            and id_clb_membresia_adeudo is not null;
    end if;
	-- =================================================================================================================
	-- Si estamos cancelando un documento verificamos si fue generado a partir de otro para regresarlo a su estatus
	-- Nombre: Jose Angeles
	-- Fecha: 2025-11-10
	-- Observaciones: Se revisa tabla de relaciones para regresar estatus al documento que origino este documento que
	-- se cancela, siempre y cuando el estatus del documento origen este como CONVERTIDO
	-- =================================================================================================================
	select id_doc_venta_encabezado_origen
	from doc_relacion
	where id_doc_venta_encabezado_destino = new.id_doc_venta_encabezado
	into v_id_doc_venta_origen;

	if new.id_doc_estatus = 3 and v_id_doc_venta_origen is not null then
		update doc_venta_encabezado set id_doc_estatus = (
			select id_doc_estatus
			from doc_venta_estatus
			where id_doc_estatus not in(4) and id_doc_venta_encabezado = v_id_doc_venta_origen
			order by id desc limit 1
			)
		where id = v_id_doc_venta_origen and id_doc_estatus = 4;
	end if;
	-- =================================================================================================================
	-- Si tenemos usuario por avisar
	-- =================================================================================================================
	for _Registro in
	    select
		    rh_empleado_org_mensaje.id_rh_empleado,
		    rh_empleado_org_mensaje.importe_minimo,
		    rh_empleado_org_mensaje.importe_maximo,
		    rh_empleado_org_mensaje.correo,
		    rh_empleado_org_mensaje.mensaje,
		    rh_empleado_org_mensaje.funcion,
		    rh_empleado.nombre || ' ' || rh_empleado.paterno as usuario
		from rh_empleado_org_mensaje
		    inner join rh_empleado
		        on rh_empleado.id = rh_empleado_org_mensaje.id_rh_empleado
		        and rh_empleado.id_rh_estatus = 1
		where
		    (rh_empleado_org_mensaje.mensaje = true or rh_empleado_org_mensaje.correo = true)
			and rh_empleado_org_mensaje.id_doc_tipo = Documento.id_doc_tipo
			and rh_empleado_org_mensaje.id_doc_estatus = new.id_doc_estatus
	loop
	    if _Registro.funcion is not null then
		    execute (replace(_Registro.funcion, '${id}', new.id_doc_venta_encabezado::varchar)) into v_funcion_aprobado;
		end if;
	    --==============================================================================================================
	    -- Si el importe del documento es mayor al importe maximo permitido
	    --==============================================================================================================
	    if _Registro.importe_maximo > 0 and Documento.saldo >= _Registro.importe_maximo and _Registro.id_rh_empleado = new.id_rh_empleado then
			RAISE EXCEPTION SQLSTATE 'E0002'
                USING
                    message = format(
                        '<p style="font-size: 12px; font-weight:bold">Documento tiene un total [%s] superior al importe permitido [%s] para cambiar estatus.</p>',
                        trim(to_char(Documento.saldo, '9,999,999,999.00')),
                        trim(to_char(_Registro.importe_maximo, '9,999,999,999.00'))
                    ),
                    detail = 'El documento deberá ser Autorizado por otro usuario.',
                    hint   = 'Confirmar limites de autorizacion.';
        end if;
        if coalesce(_Registro.importe_maximo, 0) = 0 and v_funcion_aprobado then
            --==============================================================================================================
            _Usuario := (select nombre || ' ' || paterno || ' ' || materno from rh_empleado where id = new.id_rh_empleado);
            _Fecha := (select to_char(new.fecha, 'DD-MM-YYYY HH24:MI'));
            -- =========================================================================================================
            -- Creamos el mensaje
            -- =========================================================================================================
            _Mensaje := (
                select (doc_tipo.prefijo || lpad(doc_venta_encabezado.folio::varchar, 5, '0')) || ' ' || doc_estatus.descripcion
                from doc_venta_encabezado
                    inner join doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo
                    inner join doc_estatus on doc_estatus.id = doc_venta_encabezado.id_doc_estatus
                where doc_venta_encabezado.id = new.id_doc_venta_encabezado
            );
            insert into org_mensaje(descripcion, id_rh_empleado, id_org_mensaje_estatus, id_doc_venta_encabezado, correo)
            values(
                'Documento ' || _Mensaje || ' modificado por ' || _Usuario || '[' || _Fecha || ']',
                _Registro.id_rh_empleado,
                1,
                new.id_doc_venta_encabezado,
                _Registro.correo
            );
		else
		    --==========================================================================================================
            -- Notificacion al usuario que tenga un importe maximo, al cual debemos enviar mensaje con base en su limite
            --==========================================================================================================
            if Documento.saldo between _Registro.importe_minimo and _Registro.importe_maximo and v_funcion_aprobado then
                _Mensaje := (
                    select
                        'El documento ' || (doc_tipo.prefijo || lpad(coalesce(doc_venta_encabezado.folio, 0)::varchar, 7, '0')) ||
                        ' cambio a estatus "' || doc_estatus.descripcion || '"'
                    from doc_venta_encabezado
                        inner join doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo
                        inner join doc_estatus on doc_estatus.id = doc_venta_encabezado.id_doc_estatus
                    where doc_venta_encabezado.id = new.id_doc_venta_encabezado
                );
                insert into org_mensaje(
                    descripcion, id_rh_empleado, id_org_mensaje_estatus, id2, id_rh_empleado_origen,
                    correo, id_doc_venta_encabezado
                )
                values(
                    _Mensaje || ' por ' || _Usuario,
                    _Registro.id_rh_empleado,
                    case when _Registro.mensaje then 1 else 2 end,          -- Si no tenemos registrado mensaje lo marcamos como leido, pero el registro es necesario para el correo
                    new.id_doc_venta_encabezado,
                    new.id_rh_empleado,
                    _Registro.correo,
                    new.id_doc_venta_encabezado
                );
            end if;
        end if;
	end loop;
	-- =================================================================================================================
	-- Creacion de Polizas Contables
	-- =================================================================================================================
	_id_con_poliza_encabezado := fi_co_poliza_venta(new.id_rh_empleado, new.id_doc_venta_encabezado, new.id_doc_estatus);
	if _id_con_poliza_encabezado > 0 then
		update doc_venta_estatus set id_con_poliza_encabezado = _id_con_poliza_encabezado where id = new.id;
	end if;
	-- =================================================================================================================
	-- Si tenemos estatus de origen asignamos el estatus a su documento
	-- =================================================================================================================
	EstatusOrigen := (
		select id_doc_estatus_origen
		from doc_estatus_tipo
		where
			doc_estatus_tipo.id_doc_tipo = (select id_doc_tipo from doc_compra_encabezado where id = new.id_doc_venta_encabezado)
			and doc_estatus_tipo.id_doc_estatus = new.id_doc_estatus
	);
	if coalesce(EstatusOrigen, -1) > 0 then
		select
			into DestinoOrigen
			id_doc_venta_encabezado_origen,
			id_doc_compra_encabezado_origen,
			id_fin_movimiento_encabezado_origen,
			id_con_gasto_encabezado_origen
		from doc_relacion where id_doc_venta_encabezado_destino = new.id_doc_venta_encabezado;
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
	-- Cuando aplicamos documento de devolucion de ventas, el documento origen se pone en estatus "DEVUELTO"
	-- 1018, 'Devolucion Venta'
	--==================================================================================================================
	if new.id_doc_estatus = 2 and Documento.id_doc_tipo in(1018) then
	    if (select id_doc_venta_referencia from doc_venta_encabezado where id = new.id_doc_venta_encabezado) is not null then
	        insert into doc_venta_estatus(id_doc_venta_encabezado, id_doc_estatus, id_rh_empleado, descripcion)
	        values(
	            (select id_doc_venta_referencia from doc_venta_encabezado where id = new.id_doc_venta_encabezado),
	            16,         -- Devuelto
	            new.id_rh_empleado,
	            'Documento Devuelto'
	        );
	    end if;
    end if;
	-- =================================================================================================================
	-- Si tenemos funcion registrada
	-- =================================================================================================================
	_Funcion := (select funcion from doc_estatus where id = new.id_doc_estatus);
	if _Funcion <> '' then
		_Funcion  := replace(_Funcion, '@id_rh_empleado', new.id_rh_empleado::VARCHAR);
		_Funcion  := replace(_Funcion, '@id_estatus', new.id::VARCHAR);
		_Funcion  := replace(_Funcion, '@id', new.id_doc_venta_encabezado::VARCHAR);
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
		_Funcion  := replace(_Funcion, '@id', new.id_doc_venta_encabezado::VARCHAR);
		raise notice 'select %', _Funcion;
		EXECUTE 'select ' || _Funcion;
	end if;
    return new;
    END;
$$;