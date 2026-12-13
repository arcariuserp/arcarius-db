/*
tabla que contiene la informacion detalle de la polizas contables
la sumatoria de los cargos y abonos, estarna formando los importes de la tabla de con_saldo
*/


create table con_poliza_detalle(
	id bigserial constraint pk_id_con_poliza_detalle primary key,
	id_con_poliza_encabezado bigint not null constraint fk_id_con_poliza_encabezado references con_poliza_encabezado (id),
	id_con_catalogo bigint not null,
	descripcion text,
	cargo numeric(15,2),
	abono numeric(15,2),
	referencia text,
	id_cc_catalogo bigint
		constraint fk_id_cc_catalogo
			references cc_catalogo (id),
	id_doc_venta_encabezado bigint
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado (id) match full,
	tc numeric default 0.00,
	cargo_me numeric default 0.00,
	abono_me numeric default 0.00,
	id_proveedor bigint
		constraint fk_id_proveedor
			references proveedor (id) match full,
	id_cliente bigint
		constraint fk_id_cliente
			references cliente (id) match full,
	id_fin_concepto bigint
		constraint fk_id_fin_concepto
			references fin_concepto (id) match full,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado (id) match full,
	id_fin_banco bigint
		constraint fk_id_fin_banco
			references fin_banco (id) match full,
	id_doc_estatus bigint
		constraint fk_id_doc_estatus
			references doc_estatus (id) match full,
	id_doc_compra_detalle_impuesto bigint
		constraint fk_id_doc_compra_detalle_impuesto
			references doc_compra_detalle_impuesto (id) match full,
	id_doc_venta_detalle_impuesto bigint
		constraint fk_id_doc_venta_detalle_impuesto
			references doc_venta_detalle_impuesto (id) match full,
	id_con_gasto_detalle_impuesto bigint
		constraint fk_id_con_gasto_detalle_impuesto
			references con_gasto_detalle_impuesto (id) match full,
	id_fin_movimiento_compra_referencia_impuesto bigint
		constraint fk_id_fin_movimiento_compra_referencia_impuesto
			references fin_movimiento_compra_referencia_impuesto (id) match full,
	id_fin_movimiento_venta_referencia_impuesto bigint
		constraint fk_id_fin_movimiento_venta_referencia_impuesto
			references fin_movimiento_venta_referencia_impuesto (id) match full,
	id_fin_movimiento_gasto_referencia_impuesto bigint
		constraint fk_id_fin_movimiento_gasto_referencia_impuesto
			references fin_movimiento_gasto_referencia_impuesto (id) match full,
	id_crm_proyecto bigint
		constraint fk_id_crm_proyecto
			references crm_proyecto (id) match full,
	id_inv_producto bigint
		constraint fk_id_inv_producto
			references inv_producto (id) match full,
	saldo numeric default 0.00,
	id_fin_agrupador bigint
		constraint fk_id_fin_agrupador
			references fin_agrupador (id)
);


create index idx_id_con_poliza_encabezado
	on con_poliza_detalle (id_con_poliza_encabezado);

