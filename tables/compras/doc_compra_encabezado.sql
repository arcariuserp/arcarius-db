/*
    tabla de información de encabezado de compras, la cual se utiliza para el registro de compras y su seguimiento
    Esta tabla tambien se utiliza para documentos de movimiento de inventario, como son los traspasos, ajustes y bajas de inventario.
    Tambien se utiliza para solicitudes de pago a proveedores o empleados.
*/

create table doc_compra_encabezado
(
	id bigint default nextval('doc_compra_encabezado_id_seq'::regclass) not null
		primary key,
	id_proveedor bigint not null
		constraint fk_id_proveedor
			references proveedor,
	id_doc_tipo bigint not null
		constraint fk_id_doc_tipo
			references doc_tipo,
	fecha timestamp default now() not null,
	dias integer default 0 not null,
	observaciones varchar default ''::character varying,
	domicilio varchar(255) default ''::character varying,
	referencia varchar(255) default ''::character varying,
	folio bigint,
	id_doc_tipo_referencia bigint,
	folio_referencia bigint,
	id_doc_estatus bigint default 1 not null
		constraint id_doc_estatus
			references doc_estatus,
	id_inv_almacen bigint
		constraint fk_id_inv_almacen
			references inv_almacen (id),
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado,
	hora_inicio time,
	hora_fin time,
	id_con_poliza_encabezado bigint
		constraint fk_id_con_poliza_encabezado
			references con_poliza_encabezado,
	id_doc_gasto_encabezado bigint
		constraint fk_id_doc_gasto_encabezado
			references doc_gasto_encabezado (id),
	imagen bytea,
	descuento numeric default 0,
	id_prd_lineas bigint
		constraint fk_id_prd_lineas
			references prd_lineas (id),
	id_doc_venta_encabezado bigint
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado,
	id_fin_moneda bigint default 101
		constraint fk_id_fin_moneda
			references fin_moneda,
	uuid varchar,
	id_cc_lista bigint
		constraint fk_id_cc_lista
			references cc_lista,
	fecha_entrega date default ('now'::text)::date,
	id_doc_estatus2 bigint
		constraint fk_id_doc_estatus2
			references doc_estatus2 (id) match full,
	fecha_pago date,
	tc_general numeric default 1.00
		constraint chk_tc_general
			check (tc_general > (0)::numeric),
	id_doc_tipo_clasifica bigint default 1
		constraint fk_id_doc_tipo_clasifica
			references doc_tipo_clasifica (id) match full,
	id_crm_proyecto bigint
		constraint fk_id_crm_proyecto
			references crm_proyecto,
	uuid_total numeric default 0.00,
	id_doc_compra_referencia bigint
		constraint fk_id_doc_compra_referencia
			references doc_compra_encabezado,
	id_con_presupuesto bigint,
	id_sat_usocfdi bigint
		constraint fk_id_sat_usocfdi
			references sat_usocfdi (id),
	id_doc_cobro_sat bigint
		constraint fk_id_doc_cobro_sat
			references doc_cobro_sat (id),
	id_doc_venta_metodopago bigint
		constraint fk_id_doc_venta_metodopago
			references doc_venta_metodopago (id),
	id_doc_venta_pedido bigint
		constraint fk_id_doc_venta_pedido
			references doc_venta_encabezado,
	cantidad numeric default 0.00,
	utilidad numeric default 0.00,
	fecha_inicia date,
	fecha_termina date,
	id_inv_producto bigint
		constraint fk_id_inv_producto
			references inv_producto,
	afecta_stock boolean default true,
	id_conf_sucursal bigint default 1
		constraint fk_id_conf_sucursal
			references conf_sucursal,
	id_rh_departamento bigint
		constraint fk_id_rh_departamento
			references rh_departamento,
	uuid_total_combustible numeric default 0.00,
	id_mtto_orden bigint
		constraint fk_id_mtto_orden
			references mtto_orden,
	id_rh_empleado_comprobacion bigint
		references rh_empleado,
	id_tnq_encabezado bigint
		references tnq_encabezado (id),
	id_con_activo bigint
		references con_activo,
	id_proveedor_domicilio bigint
		references proveedor_domicilio (id),
	id_rh_empleado_solicitud bigint
		references rh_empleado,
	id_doc_compra_clasificador bigint
		references doc_compra_clasificador (id),
	id_doc_venta_detalle bigint
		references doc_venta_detalle (id),
	f_xml bytea,
	f_pdf bytea,
	p_xml bytea,
	p_pdf bytea,
	afectacion date default CURRENT_DATE,
	recepcion_observacion text default ''::text,
	recepcion_folio varchar default ''::character varying,
	recepcion_fecha date,
	domicilio_entrega text default ''::text,
	id_proveedor_contacto bigint
		references proveedor_contacto (id),
	id_doc_compra_encabezado_devolucion bigint
		references doc_compra_encabezado
);