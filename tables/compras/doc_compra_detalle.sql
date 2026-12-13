/*
tabla de registro de partidas de compras, la cual se utiliza para el registro de compras y su seguimiento
*/

create table doc_compra_detalle
(
	id_doc_compra_encabezado bigint not null
		constraint id_doc_compra_encabezado
			references doc_compra_encabezado,
	id_inv_producto bigint not null
		constraint id_inv_producto
			references inv_producto,
	cantidad numeric(15,5) not null,
	descuento numeric(15,5) default 0 not null,
	precio numeric(15,5) not null,
	id bigint not null
		primary key,
	importe numeric(15,2),
	codigo varchar,
	fecha date default CURRENT_DATE,
	observaciones varchar,
	descripcion varchar,
	hora timestamp default now(),
	saldo numeric default 0.00,
	recepcion boolean default false,
	recepcion_fecha timestamp,
	descuento_general numeric default 0,
	id_inv_ubicacion_entra bigint default 1
		constraint fk_id_inv_ubicacion_entra
			references inv_ubicacion (id) match full,
	id_inv_ubicacion_sale bigint default 1
		constraint fk_id_inv_ubicacion_sale
			references inv_ubicacion (id) match full,
	id_rh_empleado_consumo bigint
		constraint fk_id_rh_empleado_consumo
			references rh_empleado match full,
	id_doc_compra_detalle bigint
		constraint fk_id_doc_compra_detalle
			references doc_compra_detalle match full,
	id_fin_moneda bigint
		constraint fk_id_fin_moneda
			references fin_moneda match full,
	tc numeric default 0.00,
	costo_ml numeric default 0.00,
	costo_me numeric default 0.00,
	conteo1 numeric,
	conteo2 numeric,
	existencia numeric,
	aceptado boolean default false,
	costo_tipo integer default 1,
	id_rh_puesto bigint
		constraint fk_id_rh_puesto
			references rh_puesto (id),
	id_con_activo bigint
		constraint fk_id_con_activo
			references con_activo,
	id_doc_venta_detalle bigint
		constraint fk_id_doc_venta_detalle
			references doc_venta_detalle (id),
	gasto_ml numeric default 0.00,
	gasto_me numeric default 0.00,
	archivo bytea,
	id_inv_almacen bigint
		constraint fk_id_inv_almacen
			references inv_almacen (id),
	afecta_inventario boolean default true,
	id_doc_compra_detalle_clasifica bigint
		constraint fk_id_doc_compra_detalle_clasifica
			references doc_compra_detalle_clasifica (id),
	id_inv_producto_division bigint
		constraint fk_id_inv_producto_division
			references inv_producto_division (id),
	fecha_entrega date,
	id_crm_proyecto bigint
		constraint fk_id_crm_proyecto
			references crm_proyecto,
	id_doc_estatus bigint
		constraint fk_id_doc_estatus
			references doc_estatus,
	bloqueado boolean default false not null,
	id_doc_compra_version bigint
		references doc_compra_version (id),
	id_crm_proyecto_tarea bigint
		references crm_proyecto_tarea,
	id_producto_unidad_equivale_detalle bigint
		references producto_unidad_equivale_detalle (id)
		constraint doc_compra_detalle_id_producto_unidad_equivale_detalle_fkey1
			references producto_unidad_equivale_detalle (id),
	cantidad_inicial numeric default 0,
	cantidad_disponible numeric default 0,
	cantidad_entregada numeric default 0
);

comment on column doc_compra_detalle.cantidad_disponible is 'Columna para colocar cantidad de material disponible en almacen, solo es necesario comprar la diferencia vs cantidad';

alter table doc_compra_detalle owner to postgres;

create index idx_id_doc_compra_encabezado
	on doc_compra_detalle (id_doc_compra_encabezado);

