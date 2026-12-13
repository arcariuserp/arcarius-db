/*
    tabla con el detalle de las partidas de gastos, cada gasto puede tener varias partidas, 
    cada partida puede tener un proveedor diferente, 
    un metodo de pago diferente, una distribucion diferente, etc.
    se utilizan centro de costos "cc_lista"
*/

create table con_gasto_detalle
(
	id bigint default nextval('con_gasto_detalle_id_seq'::regclass) not null
		constraint pk_id_con_gasto
			primary key,
	concepto varchar,
	referencia varchar,
	importe numeric default 0 not null,
	id_con_gasto_catalogo bigint not null
		constraint fk_id_con_gastos_catalogo
			references con_gasto_catalogo (id),
	id_con_gasto_encabezado bigint not null
		constraint fk_id_con_gasto_encabezado
			references con_gasto_encabezado (id),
	fecha date,
	imagen bytea,
	id_proveedor bigint
		constraint fk_id_proveedor
			references proveedor,
	id_doc_estatus bigint default 1 not null
		constraint fk_id_doc_estatis
			references doc_estatus,
	uuid varchar,
	id_pro_distribucion bigint
		constraint fk_id_pro_distribucion
			references pro_distribucion (id) match full,
	fecha_pago date,
	id_cc_lista bigint
		constraint fk_id_cc_lista
			references cc_lista (id) match full,
	id_doc_venta_metodopago bigint
		constraint fk_id_doc_venta_metodopago
			references doc_venta_metodopago (id),
	id_sat_usocfdi bigint
		constraint fk_id_sat_usocfdi
			references sat_usocfdi (id),
	id_doc_cobro_sat bigint
		constraint fk_id_doc_cobro_sat
			references doc_cobro_sat (id),
	id_con_activo bigint
		constraint fk_id_con_activo
			references con_activo,
	baseimpuesto numeric default 0.00,
	id_fin_moneda bigint
		references fin_moneda,
	tc numeric default 1.0
);