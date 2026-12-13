/*
    detalle de productos dentro de la carta porte
*/

create table log_planifica_detalle
(
	id bigserial
		primary key,
	id_log_planifica bigint not null
		references log_planifica,
	id_producto_unidad bigint not null
		references producto_unidad (id),
	id_fin_moneda bigint not null
		references fin_moneda,
	id_proveedor bigint
		references proveedor,
	cantidad numeric,
	descripcion varchar,
	valumen numeric,
	peso numeric,
	temperatura numeric,
	referencia varchar,
	costo numeric,
	precio numeric,
	id_sat_claveprodserv bigint
		references sat_claveprodserv (id)
		constraint log_planifica_detalle_id_sat_claveprodserv_fkey1
			references sat_claveprodserv (id)
		constraint log_planifica_detalle_id_sat_claveprodserv_fkey2
			references sat_claveprodserv (id),
	id_sat_claveprodservcp bigint
		references sat_claveprodservcp (id),
	id_sat_materialpeligroso bigint
		references sat_materialpeligroso
		constraint log_planifica_detalle_id_sat_materialpeligroso_fkey1
			references sat_materialpeligroso
		constraint log_planifica_detalle_id_sat_materialpeligroso_fkey2
			references sat_materialpeligroso,
	id_sat_tipoembalaje bigint
		references sat_tipoembalaje
		constraint log_planifica_detalle_id_sat_tipoembalaje_fkey1
			references sat_tipoembalaje,
	id_sat_fraccionarancelaria bigint
		references sat_fraccionarancelaria (id)
		constraint log_planifica_detalle_id_sat_fraccionarancelaria_fkey1
			references sat_fraccionarancelaria (id),
	uuidcomercioext varchar,
	descripembalaje varchar,
	id_inv_producto bigint
		references inv_producto
		constraint log_planifica_detalle_id_inv_producto_fkey1
			references inv_producto,
	id_con_activo bigint
		references con_activo,
	id_doc_venta_detalle bigint
		references doc_venta_detalle
);
