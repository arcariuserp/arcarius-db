/*
tabla hisotrica para poder tener un control de los estatus que se le han dado a una conciliacion bancaria, 
se utiliza para poder tener un control de los estatus que se le han dado a una conciliacion bancaria 
y poder tener un registro de los mismos.


se tiene un triger que se ejecuta despues de insertar un registro en esta tabla, el cual se encarga de poner el estatus
*/

create table fin_conciliacion_estatus
(
	id bigserial
		primary key,
	id_fin_conciliacion bigint not null
		constraint fk_id_fin_conciliacion
			references fin_conciliacion,
	id_doc_estatus bigint default 1 not null
		constraint fk_id_doc_estatus
			references doc_estatus (id),
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado,
	fecha timestamp default ('now'::text)::date not null,
	descripcion varchar,
	referencia varchar,
	id_doc_estatus_causa bigint
		constraint fk_id_doc_estatus_causa
			references doc_estatus_causa (id) match full
);


create trigger _tr_fin_conciliacion_estatus_inserta
	after insert
	on fin_conciliacion_estatus
	for each row
	execute procedure _tr_fin_conciliacion_estatus_inserta();


create function _tr_fin_conciliacion_estatus_inserta() returns trigger
	language plpgsql
as $$
DECLARE
	_Funcion text;
	_Mensaje varchar;
	_Usuario varchar;
	_Fecha varchar;
	_Registro record;
	_FolioNuevo bigint;
	_PolizaNumero bigint;
BEGIN
	--==================================================================================================================
	-- Ponemos el documento en el estatus que ingreso
	-- Ajustamos el folio del documento con respecto a configuracion de cambio de estatus
	--==================================================================================================================
	_FolioNuevo := (select folio 
		from doc_tipo 
		where
			id = (select id_doc_tipo from fin_conciliacion where id = new.id_fin_conciliacion)
			and id_doc_estatus2 = new.id_doc_estatus);
	if _FolioNuevo is not null then
		update fin_conciliacion set 
			id_doc_estatus = new.id_doc_estatus,
			folio = _FolioNuevo
		where id = new.id_fin_conciliacion;
		update doc_tipo set folio = folio + 1 where id = (select id_doc_tipo from fin_conciliacion where id = new.id_fin_conciliacion);
	else
		update fin_conciliacion set id_doc_estatus = new.id_doc_estatus where id = new.id_fin_conciliacion;
	end if;
	--==================================================================================================================
	-- Si tenemos usuario por avisar
	--==================================================================================================================
	for _Registro in
		select id_rh_empleado
		from rh_empleado_org_mensaje
		where
			id_doc_tipo = (select id_doc_tipo from fin_conciliacion where id = new.id_fin_conciliacion)
			and id_doc_estatus = new.id_doc_estatus
	loop
		_Usuario := (select nombre || ' ' || paterno || ' ' || materno from rh_empleado where id = new.id_rh_empleado);
		_Fecha := (select to_char(new.fecha, 'DD-MM-YYYY HH24:MI'));
		--==============================================================================================================
		-- Creamos el mensaje
		--==============================================================================================================
		_Mensaje := (
			select (doc_tipo.prefijo || lpad(fin_conciliacion.folio::varchar, 7, '0')) || ' ' || doc_estatus.descripcion
			from fin_conciliacion
				inner join doc_tipo on doc_tipo.id = fin_conciliacion.id_doc_tipo
				inner join doc_estatus on doc_estatus.id = fin_conciliacion.id_doc_estatus
			where fin_conciliacion.id = new.id_fin_conciliacion
		);
		insert into org_mensaje(descripcion, id_rh_empleado, id_org_mensaje_estatus, id2, formulario, id_rh_empleado_origen)
		values(
			'Documento ' || _Mensaje || ' por ' || _Usuario || '[' || _Fecha || ']',
			_Registro.id_rh_empleado,
			1,
			new.id_fin_conciliacion,
			'frmEstadoCuenta',
			new.id_rh_empleado);
	end loop;
	--==================================================================================================================
	-- Creamos el mensaje para los estatus de cancelada o rechazada
	--==================================================================================================================
	if new.id_doc_estatus in(3, 29) then
		_Usuario := (select nombre || ' ' || paterno || ' ' || materno from rh_empleado where id = new.id_rh_empleado);
		_Fecha := (select to_char(new.fecha, 'DD-MM-YYYY HH24:MI'));
		_Mensaje := (
			select (doc_tipo.prefijo || lpad(fin_conciliacion.folio::varchar, 7, '0')) || ' ' || doc_estatus.descripcion
			from fin_conciliacion
				inner join doc_tipo on doc_tipo.id = fin_conciliacion.id_doc_tipo
				inner join doc_estatus on doc_estatus.id = fin_conciliacion.id_doc_estatus
			where fin_conciliacion.id = new.id_fin_conciliacion
		);
		insert into org_mensaje(descripcion, id_rh_empleado, id_org_mensaje_estatus, id2, formulario, id_rh_empleado_origen)
		values(
			'Documento ' || _Mensaje || ' por ' || _Usuario || '[' || _Fecha || ']',
			( select id_rh_empleado from fin_conciliacion where id = new.id_fin_conciliacion),
			1,
			new.id_fin_conciliacion,
			'frmEstadoCuenta',
			new.id_rh_empleado);
	end if;
	--==================================================================================================================
	-- Si tenemos funcion registrada
	--==================================================================================================================
	_Funcion := (select funcion from doc_estatus where id = new.id_doc_estatus);
	if _Funcion <> '' then
		_Funcion  := replace(_Funcion, '@id_rh_empleado', new.id_rh_empleado::VARCHAR);
		_Funcion  := replace(_Funcion, '@id_estatus', new.id::VARCHAR);
		_Funcion  := replace(_Funcion, '@id', new.id_fin_conciliacion::VARCHAR);
		raise notice 'select %', _Funcion;
		EXECUTE 'select ' || _Funcion;
	end if;
	--==================================================================================================================
	-- Si tenemos funcion por tipo registrada
	--==================================================================================================================
	_Funcion := (select funcion from doc_estatus_tipo where id_doc_estatus = new.id_doc_estatus and id_doc_tipo = (select id_doc_tipo from fin_conciliacion where id = new.id_fin_conciliacion));
	if _Funcion <> '' then
		_Funcion  := replace(_Funcion, '@id_rh_empleado', new.id_rh_empleado::VARCHAR);
		_Funcion  := replace(_Funcion, '@id_estatus', new.id::VARCHAR);
		_Funcion  := replace(_Funcion, '@id', new.id_fin_conciliacion::VARCHAR);
		raise notice 'select %', _Funcion;
		EXECUTE 'select ' || _Funcion;
	end if;
        RETURN NEW;
    END;
$$;