/*
funcion para obtener el kardex de un producto en un rango de fechas, con sus atributos y divisiones
Se utiliza un cursor para devolver los resultados, ya que tenemos las divisiones y atributos en columnas dinamicas, 
por lo que no podemos devolver un record estatico.
*/

create or replace function inventario.get_crsr_kardex_v11(_id_rh_empleado bigint, _id_inv_producto bigint, _fecha1 date, _fecha2 date, _id_inv_almacen bigint, _id_inv_ubicacion bigint, _referencia character varying, micursor refcursor) returns refcursor
	language plpgsql
as $$
declare
	Texto text;
	Columnas text;
	Registro record;
	RegKardex record;
	NumeroAuxiliar bigint;
begin
	--==================================================================================================================
	-- Creamos las columna que devolveremos a partir de los atributos y divisiones
	--==================================================================================================================
	Texto := '';
	Columnas := '';
	--==================================================================================================================
	-- Creamos el Cursor
	--==================================================================================================================
	drop table if exists inv_kardex_temp;
	create temporary table inv_kardex_temp as
	    select
	        row_number() over () numero,
	        *
	    from inventario.get_kardex_v11(_id_rh_empleado, _id_inv_producto, _fecha1, _fecha2, _id_inv_almacen, _id_inv_ubicacion, _referencia);

	for RegKardex in
		select *
		from inventario.get_kardex_v11(_id_rh_empleado, _id_inv_producto, _fecha1, _fecha2, _id_inv_almacen, _id_inv_ubicacion, _referencia)
	loop
		--==============================================================================================================
		-- Buscamos como compras
		--==============================================================================================================
		NumeroAuxiliar := (select id_doc_compra_detalle from inv_stock_auxiliar where id = RegKardex.id and id_inv_stock_auxiliar is null);
		--==============================================================================================================
		-- Si no hay compra entonces es salida, y buscamos el origen
		--==============================================================================================================
		if coalesce(NumeroAuxiliar, -1) < 0 then
			NumeroAuxiliar := (select id_inv_stock_auxiliar from inv_stock_auxiliar where id = RegKardex.id and id_inv_stock_auxiliar is not null);
			NumeroAuxiliar := (select id_doc_compra_detalle from inv_stock_auxiliar where id = NumeroAuxiliar and id_inv_stock_auxiliar is null);
		end if;
		if coalesce(NumeroAuxiliar, -1) > 0 then
			for Registro in
				select
					row_number() over (order by datos.id_doc_compra_detalle, datos.orden) numero,
					*,
					case when id_doc_compra_detalle = lag(id_doc_compra_detalle) over(order by datos.id_doc_compra_detalle, datos.orden) then
						false
					else
						true
					end Principales,
					case when id_doc_compra_detalle = lead(id_doc_compra_detalle) over(order by datos.id_doc_compra_detalle, datos.orden) then
						false
					else
						true
					end insertar
				from (
					--==================================================================================================
					select
						doc_compra_detalle.id id_doc_compra_detalle,
						null id_inv_atributo,
						null::varchar descripcion,
						'0'::varchar orden,
						coalesce(doc_compra_detalle_etiqueta.descripcion, '') etiqueta,
						doc_compra_detalle.cantidad,
						doc_compra_detalle.codigo,
						coalesce(doc_compra_detalle.descripcion, inv_producto.descripcion) descripcion2,
						doc_compra_detalle.fecha_entrega,
						crm_proyecto.descripcion proyecto,
						doc_compra_detalle.precio,
						doc_compra_detalle.importe,
						coalesce(doc_compra_detalle_atributo.texto, doc_compra_detalle_atributo.valor::varchar)::varchar valor
					from doc_compra_detalle
						inner join inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto
						left join doc_compra_detalle_atributo on doc_compra_detalle_atributo.id_doc_compra_detalle = doc_compra_detalle.id
						left join doc_compra_detalle_division on doc_compra_detalle_division.id_doc_compra_detalle = doc_compra_detalle.id
						left join crm_proyecto on crm_proyecto.id = doc_compra_detalle.id_crm_proyecto
						left join doc_compra_detalle_etiqueta on doc_compra_detalle_etiqueta.id_doc_compra_detalle = doc_compra_detalle.id
					where
						doc_compra_detalle.costo_tipo = 1
						and doc_compra_detalle_atributo.id is null
						and doc_compra_detalle_division.id is null
						--and id_doc_compra_encabezado = 9272
						and doc_compra_detalle.id = NumeroAuxiliar
					union all
					select
						atributos_datos.id_doc_compra_detalle,
						inv_atributo.id,
						inv_atributo.descripcion,
						inv_atributo.orden,
						atributos_datos.etiqueta,
						atributos_datos.cantidad,
						atributos_datos.codigo,
						atributos_datos.descripcion descripcion2,
						atributos_datos.fecha_entrega,
						atributos_datos.proyecto,
						atributos_datos.precio,
						atributos_datos.importe,
						atributos_datos.valor
					from inv_atributo
						left join (
							select
								doc_compra_detalle.id id_doc_compra_detalle,
								doc_compra_detalle_atributo.id_inv_atributo,
								null::bigint id_inv_division,
								coalesce(doc_compra_detalle_etiqueta.descripcion, '') etiqueta,
								doc_compra_detalle.cantidad,
								doc_compra_detalle.codigo,
								coalesce(doc_compra_detalle.descripcion, inv_producto.descripcion) descripcion,
								doc_compra_detalle.fecha_entrega,
								crm_proyecto.descripcion proyecto,
								doc_compra_detalle.precio,
								doc_compra_detalle.importe,
								coalesce(doc_compra_detalle_atributo.texto, doc_compra_detalle_atributo.valor::varchar)::varchar valor
							from doc_compra_detalle
								inner join inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto
								inner join doc_compra_detalle_atributo on doc_compra_detalle_atributo.id_doc_compra_detalle = doc_compra_detalle.id
								left join crm_proyecto on crm_proyecto.id = doc_compra_detalle.id_crm_proyecto
								left join doc_compra_detalle_etiqueta on doc_compra_detalle_etiqueta.id_doc_compra_detalle = doc_compra_detalle.id
							where
								doc_compra_detalle.costo_tipo = 1
								--and id_doc_compra_encabezado = 9272
								and doc_compra_detalle.id = NumeroAuxiliar
						) atributos_datos on atributos_datos.id_inv_atributo = inv_atributo.id
					union all
					select
						division_datos.id_doc_compra_detalle,
						inv_division.id,
						inv_division.descripcion,
						inv_division.orden,
						division_datos.etiqueta,
						division_datos.cantidad,
						division_datos.codigo,
						division_datos.descripcion descripcion2,
						division_datos.fecha_entrega,
						division_datos.proyecto,
						division_datos.precio,
						division_datos.importe,
						division_datos.valor
					from inv_division
						left join (
							select
								doc_compra_detalle.id id_doc_compra_detalle,
								null::bigint id_inv_atributo,
								inv_division_catalogo.id_inv_division,
								coalesce(doc_compra_detalle_etiqueta.descripcion, '') etiqueta,
								doc_compra_detalle.cantidad,
								doc_compra_detalle.codigo,
								coalesce(doc_compra_detalle.descripcion, inv_producto.descripcion) descripcion,
								doc_compra_detalle.fecha_entrega,
								crm_proyecto.descripcion proyecto,
								doc_compra_detalle.precio,
								doc_compra_detalle.importe,
								inv_division_catalogo.descripcion valor
							from doc_compra_detalle
								inner join inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto
								inner join doc_compra_detalle_division on doc_compra_detalle_division.id_doc_compra_detalle = doc_compra_detalle.id
								inner join inv_division_catalogo on inv_division_catalogo.id = doc_compra_detalle_division.id_inv_division_catalogo
								left join crm_proyecto on crm_proyecto.id = doc_compra_detalle.id_crm_proyecto
								left join doc_compra_detalle_etiqueta on doc_compra_detalle_etiqueta.id_doc_compra_detalle = doc_compra_detalle.id
							where
								doc_compra_detalle.costo_tipo = 1
								--and id_doc_compra_encabezado = 9272
								and doc_compra_detalle.id = NumeroAuxiliar
						) division_datos on division_datos.id_inv_division = inv_division.id
					union all
					select
						doc_compra_detalle.id id_doc_compra_detalle,
						null::bigint id_inv_caracteristica,
						'Caracteristica' descripcion,
						string_agg(inv_caracteristica.codigo, ',') orden,
						coalesce(doc_compra_detalle_etiqueta.descripcion, '') etiqueta,
						doc_compra_detalle.cantidad,
						doc_compra_detalle.codigo,
						coalesce(doc_compra_detalle.descripcion, inv_producto.descripcion) descripcion,
						doc_compra_detalle.fecha_entrega,
						crm_proyecto.descripcion proyecto,
						doc_compra_detalle.precio,
						doc_compra_detalle.importe,
						string_agg(inv_caracteristica.codigo, ',') valor
					from doc_compra_detalle
						inner join inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto
						inner join doc_compra_detalle_caracteristica on doc_compra_detalle_caracteristica.id_doc_compra_detalle = doc_compra_detalle.id
						inner join inv_caracteristica on inv_caracteristica.id = doc_compra_detalle_caracteristica.id_inv_caracteristica
						left join crm_proyecto on crm_proyecto.id = doc_compra_detalle.id_crm_proyecto
						left join doc_compra_detalle_etiqueta on doc_compra_detalle_etiqueta.id_doc_compra_detalle = doc_compra_detalle.id
					where
						doc_compra_detalle.costo_tipo = 1
						--and id_doc_compra_encabezado = 9272
						and doc_compra_detalle.id = NumeroAuxiliar
					group by
						doc_compra_detalle.id,
						inv_producto.id,
						crm_proyecto.id,
						doc_compra_detalle_etiqueta.id
					) as datos
				where
					datos.descripcion2 is not null
				order by
					datos.id_doc_compra_detalle,
					datos.orden
			loop
				if Registro.descripcion is not null then
					execute format('alter table inv_kardex_temp add column if not exists %I varchar', Registro.descripcion);
					Columnas := Columnas || ',"' || Registro.descripcion || '" = ''' || Registro.valor || '''';
					if Registro.insertar then
						execute 'update inv_kardex_temp set ' || substring(Columnas, 2) || ' where id = ' || RegKardex.id ;
						Texto := '';
						Columnas := '';
					end if;
				end if;
			end loop;
		end if;
	end loop;
	--==================================================================================================================
	-- Consultamos la tabla temproral y asignamos los datos al cursor
	--==================================================================================================================
	open MiCursor for execute 'select * from inv_kardex_temp order by numero';
	--==================================================================================================================
	-- Regresamos el cursor
	--==================================================================================================================
	return MiCursor;
end;
$$;