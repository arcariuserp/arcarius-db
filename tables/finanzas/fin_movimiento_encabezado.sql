/*
tabla de registro de los movimientos financieros, tanto de cobro a clientes como de pago a proveedores.
pago empleados, retiros o depositos bancarios, pagos de nominas, etc.
*/

create table fin_movimiento_encabezado
(
	id bigint not null
		constraint pk_id_fin_movimiento_encabezado
			primary key,
	fecha date not null,
	descripcion varchar,
	folio bigint not null,
	cantidad numeric not null,
	id_fin_banco bigint not null
		constraint fk_id_fin_banco
			references fin_banco (id),
	referencia varchar,
	id_proveedor bigint
		constraint fk_id_proveedor
			references proveedor (id),
	id_cliente bigint
		constraint fk_id_cliente
			references cliente (id),
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	id_doc_tipo bigint not null
		constraint fk_id_doc_tipo
			references doc_tipo,
	folio_cheque integer,
	id_doc_estatus bigint
		constraint fk_id_doc_estatus
			references doc_estatus (id),
	ajuste numeric default 0,
	imagen bytea,
	id_con_poliza_encabezado bigint
		constraint fk_id_con_poliza_encabezado
			references con_poliza_encabezado (id),
	id_fin_banco_destino bigint
		constraint fk_id_fin_banco_destino
			references fin_banco (id),
	anticipo boolean default false not null,
	id_fin_concepto bigint
		constraint fk_id_fin_concepto
			references fin_concepto (id),
	tc numeric default 0.00,
	cuenta_destino varchar,
	id_fin_banco_catalogo bigint
		constraint fk_id_fin_banco_catalogo
			references fin_banco_catalogo (id) match full,
	id_doc_cobro bigint
		constraint fk_id_doc_cobro
			references doc_cobro (id) match full,
	comision numeric default 0.00,
	uuid varchar,
	uuid_total numeric default 0.00,
	isr numeric default 0.00,
	interes numeric default 0.00,
	iva numeric default 0.00,
	id_fin_movimiento_encabezado bigint
		constraint fk_id_fin_movimiento_encabezado
			references fin_movimiento_encabezado,
	uuid_pago_recibido varchar,
	uuid_pago_fecha date,
	uuid_pago_monto numeric,
	uuid_pago_archivo bytea,
	fecha_registro timestamp,
	id_fin_movimiento_anticipo bigint
		constraint fk_id_fin_movimiento_anticipo
			references fin_movimiento_encabezado,
	cantidad_anticipo numeric default 0.00,
	id_fin_transaccion_tipo bigint
		references fin_transaccion_tipo (id),
	id_fin_proposito bigint
		references fin_proposito (id),
	tc_local numeric default 1.00,
	folio_bajio varchar,
	afectacion date default CURRENT_DATE,
	constraint uq_fin_movimiento_encabezado_folio
		unique (id_doc_tipo, folio)
);