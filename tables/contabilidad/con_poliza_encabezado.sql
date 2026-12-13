/*
    encabezado de las polizas contables, cada poliza puede tener varias partidas, 
    cc_catalogo corresponde al centro de costos de la poliza
*/

create table con_poliza_encabezado
(
	id integer not null
		constraint pk_id_con_poliza_encabezado
			primary key,
	numero integer,
	descripcion text,
	fecha date,
	id_con_poliza_tipo integer
		constraint fk_id_con_poliza_tipo
			references con_poliza_tipo (id),
	id_con_poliza_estatus bigint
		constraint fk_id_con_poliza_estatus
			references con_poliza_estatus (id),
	id_cc_catalogo bigint
		constraint con_poliza_encabezado_fk
			references cc_catalogo (id),
	id_conf_empresa bigint default 1
		constraint fk_id_conf_empresa
			references conf_empresa (id),
	id_poliza_encabezado bigint
		constraint fk_id_poliza_encabezado
			references con_poliza_encabezado,
	observaciones varchar,
	tc_general numeric default 0.00,
	id_fin_moneda bigint default 1
		constraint fk_id_fin_moneda
			references fin_moneda match full,
	id_periodo bigint not null
		constraint fk_id_periodo
			references periodo (id) match full,
	id_doc_venta_encabezado bigint
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado,
	id_doc_compra_encabezado bigint
		constraint fk_id_doc_compra_encabezado
			references doc_compra_encabezado,
	id_con_gasto_encabezado bigint
		constraint fk_id_con_gasto_encabezado
			references con_gasto_encabezado,
	id_fin_movimiento_encabezado bigint
		constraint fk_id_fin_movimiento_encabezado
			references fin_movimiento_encabezado,
	id_doc_estatus bigint
		constraint fk_id_doc_estatus
			references doc_estatus,
	fecha_registro timestamp default now(),
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	id_con_poliza_cancela bigint
		constraint fk_id_con_poliza_cancela
			references con_poliza_encabezado,
	id_nom_nomina bigint
		constraint fk_id_nom_nomina
			references nom_nomina (id),
	afectacion date
);
