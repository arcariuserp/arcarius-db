create or replace function venta.get_cliente(p_id_rh_empleado bigint, p_id_cliente bigint) returns jsonb
	language plpgsql
as $$
declare
	Resultado jsonb;
begin
	--==================================================================================================================
	-- Fecha: 2021-11-25
	-- Nombre: Jonathan
	-- Observaciones: Devolvemos el cliente que se desea consultar en formato JSON
	--==================================================================================================================
	select
		row_to_json(datos)
	from (
		select
            cliente.id,
            cliente.codigo,
            cliente.nombre,
            cliente.paterno,
            cliente.materno,
            cliente.correo,
            cliente.tel_movil,
            cliente.tel_oficina,
            cliente.tel_fax,
            cliente.estatus,
            cliente.id_cliente_clasifica,
            cliente.fecha_ingreso,
            cliente.rfc,
            cliente.id_con_catalogo,
            con_contable.cuenta con_contable,
            con_contable.descripcion descripcion_contable,
            cliente.id_con_catalogo_anticipo,
            con_contable_anticipo.cuenta con_anticipo,
            con_contable_anticipo.descripcion descripcion_anticipo,
            cliente.id_cliente_origen,
            cliente. referencia_bancaria,
            cliente.twitter,
            cliente. whatsapp,
            cliente.id_fiscal,
            cliente.id_cliente_potencial,
            cliente.limite_credito,
            cliente.descuento,
            cliente.dias,
            cliente.hora_limite,
            cliente.url,
            cliente.observaciones,
            cliente.logo,
            cliente_potencial.nombre as cliente_potencial,
            cliente.id_cliente,
            cliente_relacion.nombre || ' ' || cliente_relacion.paterno || ' ' || cliente_relacion.materno as cliente_relacion,
            coalesce(cliente.id_sat_regimenfiscal,-1) as id_sat_regimenfiscal
        from public.cliente
            left join public.cliente cliente_relacion on cliente_relacion.id = cliente.id_cliente
            left join public.cliente_potencial on cliente_potencial.id = cliente.id_cliente_potencial
            left join public.con_catalogo con_contable on con_contable.id = cliente.id_con_catalogo
            left join public.con_catalogo con_contable_anticipo on con_contable_anticipo.id = cliente.id_con_catalogo_anticipo
        where
            cliente.id = p_id_cliente
	) as datos
	into Resultado;
	--==================================================================================================================
	return Resultado;
end;
$$;