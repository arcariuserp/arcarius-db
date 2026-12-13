/*
tabla para el seguimiento e historial de los estatus de los movimientos financieros, para poder tener 
un registro de los cambios de estatus que se han hecho a un movimiento financiero.

Se tiene un triger el cual se activa al insertar un registro en esta tabla, el cual hace ejecuta una serie de
procesos como se describe en la funcion _tr_fin_movimiento_estatus_inserta.
*/


create table fin_movimiento_estatus
(
	id_fin_movimiento_encabezado bigint not null
		constraint fk_id_fin_movimiento_encabezado
			references fin_movimiento_encabezado (id),
	id_doc_estatus bigint default 1 not null
		constraint fk_id_doc_estatus
			references doc_estatus (id),
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado (id),
	fecha timestamp default now() not null,
	id bigserial
		primary key,
	descripcion varchar,
	referencia varchar,
	id_doc_estatus_causa bigint
		constraint fk_id_doc_estatus_causa
			references doc_estatus_causa (id) match full,
	id_con_poliza_encabezado bigint
		constraint fk_id_con_poliza_encabezado
			references con_poliza_encabezado (id) match full
);


create trigger tr_fin_movimiento_estatus_inserta
	after insert
	on fin_movimiento_estatus
	for each row
	execute procedure _tr_fin_movimiento_estatus_inserta();

create function _tr_fin_movimiento_estatus_inserta() returns trigger
	language plpgsql
as $$
DECLARE
	_Funcion text;
	_id_fin_movimiento_relacion bigint;
    _id_doc_tipo bigint;
    _id_con_poliza_encabezado bigint;
BEGIN
	-- =================================================================================================================
	-- Si el movimiento es devolucion, regresamos los documentos relacionados a su estatus de aplicados
	-- =================================================================================================================
	select 
	       into _id_fin_movimiento_relacion, _id_doc_tipo
	       id_fin_movimiento_encabezado, id_doc_tipo 
	from fin_movimiento_encabezado 
	where 
	      id = new.id_fin_movimiento_encabezado;
	if _id_fin_movimiento_relacion is not null then
		--=================================================================================================================
		-- Regresamos a Aplicados los documentos de venta cobrados
		--=================================================================================================================
		insert into doc_venta_estatus(id_doc_venta_encabezado, id_doc_estatus, id_rh_empleado, fecha)
		select id, 2, new.id_rh_empleado, now() 
		from doc_venta_encabezado
		where
			id_doc_estatus = 5 and id in(
				select id_doc_venta_encabezado from fin_movimiento_venta_referencia where id_fin_movimiento_encabezado = _id_fin_movimiento_relacion
			);

		delete from fin_movimiento_venta_referencia where id_fin_movimiento_encabezado = _id_fin_movimiento_relacion;
		--=================================================================================================================
		-- Regresamos a Aplicados los documentos de compra pagados
		--=================================================================================================================
		insert into doc_compra_estatus(id_doc_compra_encabezado, id_doc_estatus, id_rh_empleado, fecha)
		select id, 2, new.id_rh_empleado, now()
		from doc_compra_encabezado 
		where
			id_doc_estatus = 5 and id in(
				select id_doc_compra_encabezado from fin_movimiento_compra_referencia where id_fin_movimiento_encabezado = _id_fin_movimiento_relacion
			);
		delete from fin_movimiento_compra_referencia where id_fin_movimiento_encabezado = _id_fin_movimiento_relacion;
		--=================================================================================================================
		-- Regresamos a Aplicados los gastos pagados
		--=================================================================================================================
		update con_gasto_detalle set id_doc_estatus = 2 where id_doc_estatus = 5 and id in(
			select id_con_gasto_detalle from fin_movimiento_gasto_referencia where id_fin_movimiento_encabezado = _id_fin_movimiento_relacion
			);
		delete from fin_movimiento_gasto_referencia where id_fin_movimiento_encabezado = _id_fin_movimiento_relacion;
		--=========================================================================================================================
	end if;
	-- =================================================================================================================
	-- Si tenemos que contabilizar
	-- =================================================================================================================
	_id_con_poliza_encabezado := fi_co_poliza_movimiento(new.id_rh_empleado, new.id_fin_movimiento_encabezado, new.id_doc_estatus);
	if _id_con_poliza_encabezado > 0 then
		update fin_movimiento_estatus set id_con_poliza_encabezado = _id_con_poliza_encabezado where id = new.id;
	end if;
	-- =================================================================================================================
	-- Si tenemos configurado envio de correo al cambio de estatus, lo registramos en System Actividad
	-- =================================================================================================================
	if coalesce(
    	(select envia_correo from doc_estatus_tipo
    	where
    		id_doc_tipo = (select id_doc_tipo from fin_movimiento_encabezado where id = new.id_fin_movimiento_encabezado)
    		and id_doc_estatus = new.id_doc_estatus )
    , false) then
		insert into sys_actividad(id_fin_movimiento_encabezado, correo, observaciones)
		values(
			new.id_fin_movimiento_encabezado,
			true,
			'Generado por cambio de Estatus en Movimiento Financiero'
		);
	end if;
	-- =================================================================================================================
	-- Si tenemos funcion registrada
	-- =================================================================================================================
	_Funcion := (select funcion from doc_estatus where id = new.id_doc_estatus);
	if _Funcion <> '' then
		_Funcion  := replace(_Funcion, '@id_rh_empleado', new.id_rh_empleado::VARCHAR);
		_Funcion  := replace(_Funcion, '@id_estatus', new.id::VARCHAR);
		_Funcion  := replace(_Funcion, '@id', new.id_fin_movimiento_encabezado::VARCHAR);
		raise notice 'select %', _Funcion;
		EXECUTE 'select ' || _Funcion;
	end if;
	-- =================================================================================================================
	-- Si tenemos funcion por tipo registrada
	-- =================================================================================================================
	_Funcion := (select funcion from doc_estatus_tipo where id_doc_estatus = new.id_doc_estatus and id_doc_tipo = (select id_doc_tipo from fin_movimiento_encabezado where id = new.id_fin_movimiento_encabezado));
	if _Funcion <> '' then
		_Funcion  := replace(_Funcion, '@id_rh_empleado', new.id_rh_empleado::VARCHAR);
		_Funcion  := replace(_Funcion, '@id_estatus', new.id::VARCHAR);
		_Funcion  := replace(_Funcion, '@id', new.id_fin_movimiento_encabezado::VARCHAR);
		raise notice 'select %', _Funcion;
		EXECUTE 'select ' || _Funcion;
	end if;
	RETURN NEW;
END;
$$;