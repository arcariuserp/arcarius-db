/*
    tabla con los encabezado y comprobaciones de los gastos, cada gasto puede tener varias partidas,
*/

create table con_gasto_encabezado
(
	id bigint default nextval('con_gasto_encabezado_id_seq'::regclass) not null
		constraint pk_id_con_gasto_encabezado
			primary key,
	id_doc_estatus bigint not null
		constraint fk_id_doc_estatus
			references doc_estatus,
	fecha date,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	id_proveedor bigint
		constraint fk_id_proveedor
			references proveedor,
	id_cc_catalogo bigint
		constraint fk_id_cc_catalogo
			references cc_catalogo (id),
	id_con_poliza_encabezado bigint
		constraint fk_id_con_poliza_encabezado
			references con_poliza_encabezado (id),
	descripcion varchar,
	referencia varchar,
	id_crm_proyecto bigint
		constraint fk_id_crm_proyecto
			references crm_proyecto match full,
	id_con_comprobacion bigint
		constraint fk_id_con_comprobacion
			references con_comprobacion (id) match full,
	id_fin_movimiento_encabezado bigint
		constraint fk_id_fin_movimiento_encabezado
			references fin_movimiento_encabezado match full,
	id_doc_venta_encabezado bigint
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado,
	id_doc_compra_encabezado bigint
		constraint fk_id_doc_compra_encabezado
			references doc_compra_encabezado,
	ctrl_pedimento varchar,
	id_rh_departamento bigint
		constraint fk_id_rh_departamento
			references rh_departamento (id),
	id_fin_moneda bigint default 101
		references fin_moneda,
	id_conf_empresa bigint default 1 not null,
	afectacion date default CURRENT_DATE
);