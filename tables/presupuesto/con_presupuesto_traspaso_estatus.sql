/*
    Tabla del historial de cambios de estatus de los traspasos de presupuesto
    Trigger: con_presupuesto_traspaso_estatus_insert encargado de cambiar el estatus y folio en caso de no existir, 
    cuando se inserta un registro dentro de esta tabla.
*/

create table if not exists con_presupuesto_traspaso_estatus(
	id bigserial primary key,
	id_con_presupuesto_traspaso bigint not null references con_presupuesto_traspaso,
	id_doc_estatus bigint default 1 not null references doc_estatus,
	id_rh_empleado bigint not null references rh_empleado,
	fecha timestamp default now() not null,
	descripcion varchar,
	referencia varchar
);

create or replace function _tr_con_presupuesto_traspaso_estatus_inserta() returns trigger
	language plpgsql
as $$
DECLARE
	_Funcion text;
	_Mensaje varchar;
	_Usuario varchar;
	_Registro record;
	Documento record;
BEGIN
	--==================================================================================================================
	-- Obtenemos datos generales del documento
	--==================================================================================================================
	select
		con_presupuesto_traspaso.id,
		con_presupuesto_traspaso.id_doc_tipo,
		con_presupuesto_traspaso.fecha,
		doc_tipo.prefijo || lpad(con_presupuesto_traspaso.folio::varchar, 7, '0') as folio
	from con_presupuesto_traspaso
	    inner join doc_tipo on doc_tipo.id = con_presupuesto_traspaso.id_doc_tipo
	where
	    con_presupuesto_traspaso.id = new.id_con_presupuesto_traspaso
	into Documento;
	--==================================================================================================================
	-- Validamos si el documento esta "Cancelado" ya no puede ser Modificado
	--==================================================================================================================
	if (
		select
			count(con_presupuesto_traspaso_estatus.id)
		from con_presupuesto_traspaso_estatus
			inner join con_presupuesto_traspaso on con_presupuesto_traspaso.id = con_presupuesto_traspaso_estatus.id_con_presupuesto_traspaso
		where
			con_presupuesto_traspaso_estatus.id_doc_estatus = 3
			and con_presupuesto_traspaso.id = new.id_con_presupuesto_traspaso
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
		from con_presupuesto_traspaso_estatus
			inner join con_presupuesto_traspaso on con_presupuesto_traspaso.id = con_presupuesto_traspaso_estatus.id_con_presupuesto_traspaso
			inner join doc_estatus_tipo
				on doc_estatus_tipo.id_doc_tipo = con_presupuesto_traspaso.id_doc_tipo
				and doc_estatus_tipo.id_doc_estatus = new.id_doc_estatus
				and doc_estatus_tipo.id_doc_estatus = con_presupuesto_traspaso_estatus.id_doc_estatus
		where
			con_presupuesto_traspaso.id = new.id_con_presupuesto_traspaso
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
	-- Ponemos el documento en el estatus que ingreso
	-- Ajustamos el folio del documento con respecto a configuracion de cambio de estatus
	-- =================================================================================================================
    if Documento.folio is null then
        update con_presupuesto_traspaso set
            id_doc_estatus = new.id_doc_estatus,
            folio = doc_tipo.folio
        from doc_tipo
        where
            doc_tipo.id = con_presupuesto_traspaso.id_doc_tipo
            and con_presupuesto_traspaso.id = new.id_con_presupuesto_traspaso;
        update doc_tipo set folio = folio + 1 where id = Documento.id_doc_tipo;
    else
        update con_presupuesto_traspaso set id_doc_estatus = new.id_doc_estatus where id = new.id_con_presupuesto_traspaso;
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
        _Mensaje := (
            select
                'El documento ' || (doc_tipo.prefijo || lpad(coalesce(con_presupuesto_traspaso.folio, 0)::varchar, 7, '0')) ||
                ' cambio a estatus "' || doc_estatus.descripcion || '"'
            from con_presupuesto_traspaso
                inner join doc_tipo on doc_tipo.id = con_presupuesto_traspaso.id_doc_tipo
                inner join doc_estatus on doc_estatus.id = con_presupuesto_traspaso.id_doc_estatus
            where con_presupuesto_traspaso.id = new.id_con_presupuesto_traspaso
        );
        insert into org_mensaje(
            descripcion, id_rh_empleado, id_org_mensaje_estatus, id_rh_empleado_origen,
            correo, id_con_presupuesto_traspaso
        )
        values(
            _Mensaje || ' por ' || _Usuario,
            _Registro.id_rh_empleado,
            case when _Registro.mensaje then 1 else 2 end,          -- Si no tenemos registrado mensaje lo marcamos como leido, pero el registro es necesario para el correo
            new.id_rh_empleado,
            _Registro.correo,
            new.id_con_presupuesto_traspaso
        );
	end loop;
	-- =================================================================================================================
	-- Si tenemos funcion por tipo registrada
	-- =================================================================================================================
	_Funcion := (select funcion from doc_estatus_tipo where id_doc_estatus = new.id_doc_estatus and id_doc_tipo = Documento.id_doc_tipo);
	if _Funcion <> '' then
		_Funcion  := replace(_Funcion, '@id_rh_empleado', new.id_rh_empleado::VARCHAR);
		_Funcion  := replace(_Funcion, '@id_estatus', new.id::VARCHAR);
		_Funcion  := replace(_Funcion, '@id', new.id_con_presupuesto_traspaso::VARCHAR);
		raise notice 'select %', _Funcion;
		EXECUTE 'select ' || _Funcion;
	end if;
        RETURN NEW;
    END;
$$;

create trigger _tr_con_presupuesto_traspaso
	after insert
	on con_presupuesto_traspaso_estatus
	for each row
	execute procedure _tr_con_presupuesto_traspaso_estatus_inserta();