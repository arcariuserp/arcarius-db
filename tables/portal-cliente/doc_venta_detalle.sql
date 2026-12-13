/*
    tabla detalle de ventas, relacionada con inv_producto y doc_venta_encabezado
    aqui van los precios, descuentos, cantidades y demas detalles de la venta
*/

create table doc_venta_detalle
(
	id_doc_venta_encabezado bigint not null
		constraint id_doc_encabezado
			references doc_venta_encabezado,
	id_inv_producto bigint not null
		constraint id_inv_producto
			references inv_producto (id),
	cantidad numeric(15,6) not null,
	descuento numeric default 0 not null,
	precio numeric(17,6) not null,
	id bigint not null
		primary key,
	importe numeric(17,6),
	codigo varchar,
	observaciones varchar,
	descripcion varchar,
	id_inv_producto_extra bigint
		constraint fk_id_inv_producto_extra
			references inv_producto (id),
	despachado boolean default false,
	liberado boolean default false,
	conteo integer default 0 not null,
	cuenta varchar,
	descuento_general numeric default 0,
	comanda varchar,
	hora timestamp default now(),
	tc numeric default 1.00,
	ped_numero varchar,
	ped_fecha date,
	ped_aduana varchar,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado (id),
	id_doc_venta_detalle_agrupa bigint
		constraint fk_id_doc_venta_detalle_agrupa
			references doc_venta_detalle_agrupa (id),
	id_doc_tipo_conversion bigint
		constraint fk_id_doc_tipo_conversion
			references doc_tipo (id),
	eliminar boolean default false,
	id_doc_venta_detalle bigint
		constraint fk_id_doc_venta_detalle
			references doc_venta_detalle match full,
	agrupadora boolean default false,
	id_clb_membresia_adeudo bigint
		constraint fk_clb_membresia_adeudo
			references clb_membresia_adeudo (id),
	fecha_vencimiento date,
	id_rh_empleado_anticipo bigint
		constraint fk_id_rh_empleado_anticipo
			references rh_empleado (id) match full,
	id_clb_membresia_contacto_anticipo bigint
		constraint fk_id_clb_membresia_contacto_anticipo
			references clb_membresia_contacto (id) match full,
	id_doc_tiempo bigint
		constraint fk_id_doc_tiempo
			references doc_tiempo (id) match full,
	id_inv_ubicacion bigint default 1
		constraint fk_id_inv_ubicacion
			references inv_ubicacion (id) match full,
	aceptado boolean default false,
	id_tal_equipo bigint
		constraint fk_id_tal_equipo
			references tal_equipo (id) match full,
	id_ren_equipo bigint
		constraint fk_id_ren_equipo
			references ren_equipo (id) match full,
	precio_original numeric,
	id_fin_moneda bigint
		constraint fk_id_fin_moneda
			references fin_moneda (id) match full,
	id_inv_propiedad bigint
		constraint fk_id_inv_propiedad
			references inv_propiedad (id),
	prop_valor varchar,
	prop_serie varchar,
	prop_texto varchar,
	prop_fecha date,
	id_doc_venta_detalle_origen bigint
		constraint fk_id_doc_venta_detalle_origen
			references doc_venta_detalle,
	archivo bytea,
	id_rh_empleado_entrega bigint
		constraint fk_id_rh_empleado_entrega
			references rh_empleado (id),
	fecha_entrega timestamp default now(),
	id_inv_almacen bigint
		constraint fk_id_inv_almacen
			references inv_almacen (id),
	afecta_inventario boolean default true,
	hospitalizado boolean default false,
	utilidad numeric default 0.00,
	id_doc_estatus bigint
		constraint fk_id_doc_estatus
			references doc_estatus (id),
	bloqueado boolean default false not null,
	costo numeric default 0.0,
	id_doc_venta_descuento bigint
		references doc_venta_descuento (id),
	id_inv_producto_origen bigint
		references inv_producto (id),
	id_producto_unidad_equivale_detalle bigint
		references producto_unidad_equivale_detalle (id)
		constraint doc_venta_detalle_id_producto_unidad_equivale_detalle_fkey1
			references producto_unidad_equivale_detalle (id),
	alterno varchar,
	partida integer,
	cuentapredial varchar default ''::character varying,
	taller boolean default false
);