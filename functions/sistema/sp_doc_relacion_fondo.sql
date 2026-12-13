-- A partir de un id de documentos buscamor todas las relaciones
-- Esta funcion es recursiva y devuelve un array con los ids de los documentos relacionados

create function sp_doc_relacion_fondo(numeroventa bigint, numerocompra bigint, numerofinanza bigint, numerogasto bigint, numeromtto bigint) returns bigint[]
	language plpgsql
as $$
declare
	Elemento record;
	Respuesta varchar[];
	RespuestaRecibida varchar[];
begin
	--==================================================================================================================
	-- A partir de un id de documentos buscamor todas las relaciones
	--==================================================================================================================
	if NumeroVenta > 0 then
		--==============================================================================================================
		-- Buscamos los origenes
		--==============================================================================================================
		select
			id,
			array[id_doc_venta_encabezado_origen,
			id_doc_compra_encabezado_origen,
			id_fin_movimiento_encabezado_origen,
			id_con_gasto_encabezado_origen,
			id_mtto_orden_origen] datos,
			id_doc_venta_encabezado_origen,
			id_doc_compra_encabezado_origen,
			id_fin_movimiento_encabezado_origen,
			id_con_gasto_encabezado_origen,
			id_mtto_orden_origen
		from doc_relacion
		where
			id_doc_venta_encabezado_destino = NumeroVenta
		into Elemento;
		if coalesce(Elemento.id, -1) > 0 then
			raise notice 'Elemento: %', Elemento;
			Respuesta := Elemento.datos;
			RespuestaRecibida := sp_doc_relacion_fondo(
				Elemento.id_doc_venta_encabezado_origen,
				Elemento.id_doc_compra_encabezado_origen,
				Elemento.id_fin_movimiento_encabezado_origen,
				Elemento.id_con_gasto_encabezado_origen,
				Elemento.id_mtto_orden_origen
			);
			if RespuestaRecibida is not null then
				raise notice 'RespuestaRecibida: %', RespuestaRecibida;
				Respuesta := RespuestaRecibida;
			end if;
		end if;
	end if;
	if NumeroCompra > 0 then
		--==============================================================================================================
		-- Buscamos los origenes
		--==============================================================================================================
		select
			id,
			array[id_doc_venta_encabezado_origen,
			id_doc_compra_encabezado_origen,
			id_fin_movimiento_encabezado_origen,
			id_con_gasto_encabezado_origen,
			id_mtto_orden_origen] datos,
			id_doc_venta_encabezado_origen,
			id_doc_compra_encabezado_origen,
			id_fin_movimiento_encabezado_origen,
			id_con_gasto_encabezado_origen,
			id_mtto_orden_origen
		from doc_relacion
		where
			id_doc_compra_encabezado_destino = NumeroCompra
		into Elemento;
		if coalesce(Elemento.id, -1) > 0 then
			raise notice 'Elemento: %', Elemento;
			Respuesta := Elemento.datos;
			RespuestaRecibida := sp_doc_relacion_fondo(
				Elemento.id_doc_venta_encabezado_origen,
				Elemento.id_doc_compra_encabezado_origen,
				Elemento.id_fin_movimiento_encabezado_origen,
				Elemento.id_con_gasto_encabezado_origen,
				Elemento.id_mtto_orden_origen
			);
			if RespuestaRecibida is not null then
				raise notice 'RespuestaRecibida: %', RespuestaRecibida;
				Respuesta := RespuestaRecibida;
			end if;
		
		end if;
	end if;
	if NumeroFinanza > 0 then
		select
			id,
			array[id_doc_venta_encabezado_origen,
			id_doc_compra_encabezado_origen,
			id_fin_movimiento_encabezado_origen,
			id_con_gasto_encabezado_origen,
			id_mtto_orden_origen] datos,
			id_doc_venta_encabezado_origen,
			id_doc_compra_encabezado_origen,
			id_fin_movimiento_encabezado_origen,
			id_con_gasto_encabezado_origen,
			id_mtto_orden_origen
		from doc_relacion
		where
			id_fin_movimiento_encabezado_destino = NumeroFinanza
		into Elemento;
		if coalesce(Elemento.id, -1) > 0 then
			raise notice 'Elemento: %', Elemento;
			Respuesta := Elemento.datos;
			RespuestaRecibida := sp_doc_relacion_fondo(
				Elemento.id_doc_venta_encabezado_origen,
				Elemento.id_doc_compra_encabezado_origen,
				Elemento.id_fin_movimiento_encabezado_origen,
				Elemento.id_con_gasto_encabezado_origen,
				Elemento.id_mtto_orden_origen
			);
			if RespuestaRecibida is not null then
				raise notice 'RespuestaRecibida: %', RespuestaRecibida;
				Respuesta := RespuestaRecibida;
			end if;
		end if;
	end if;
	if NumeroGasto > 0 then

	end if;
	if NumeroMtto > 0 then

	end if;
	return Respuesta;
end;
$$;