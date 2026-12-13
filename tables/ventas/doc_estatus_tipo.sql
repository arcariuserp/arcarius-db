/*
    tabla de configuraciones y combinaciones de estatus para todos los documentos (compra, venta, gasto, nomina, etc) de arcarius, para poder llevar un control de los cambios de estatus y poder hacer auditorías.
    También se utiliza para seguimiento del flujo de cambios de estatus de los documentos, 
    por ejemplo; para poder autorizar una cotización, primero debe estar en estatus "solicitado" 
    y después pasar a estatus "autorizado" y finalmente a estatus "cerrado"
*/

create table doc_estatus_tipo
(
	id bigint default nextval('doc_estatus_tipo_id_seq'::regclass) not null
		primary key,
	id_doc_estatus bigint
		constraint fk_id_doc_estatus
			references doc_estatus match full,
	id_doc_tipo bigint
		constraint fk_id_doc_tipo
			references doc_tipo match full,
	id_anterior bigint
		constraint fk_id_anterior
			references doc_estatus_tipo match full,
	manual boolean default false,
	color varchar,
	funcion text,
	afectacion boolean default false,
	edicion boolean default false,
	comentario boolean default false,
	repetir boolean default false,
	venta boolean default false,
	cierre boolean default false,
	archivo boolean default false,
	uuid boolean default false,
	autoriza boolean default false,
	id_con_accion bigint
		constraint fk_id_con_accion
			references con_accion (id),
	importable boolean default false,
	prorrateo boolean default false,
	id_doc_estatus_origen bigint
		constraint fk_id_doc_estatus_origen
			references doc_estatus,
	ajusta_precio boolean default false not null,
	ajusta_costo boolean default false,
	cobrable boolean default false,
	envia_correo boolean default false,
	id_inv_almacen_entra bigint
		constraint fk_id_inv_almacen_entra
			references inv_almacen (id),
	id_inv_almacen_sale bigint
		constraint fk_id_inv_almacen_sale
			references inv_almacen (id),
	aumenta boolean default true not null,
	disminuye boolean default false not null,
	ajusta boolean default false not null,
	traspaso boolean default false not null,
	factor_conversion_entra boolean default false not null,
	factor_conversion_sale boolean default false not null,
	transforma boolean default false not null,
	estatus_detalle boolean default false not null,
	bloqueo_detalle boolean default false not null,
	pedido boolean default false,
	produccion boolean default false,
	preparado boolean default false,
	consignacion boolean default false,
	backorder boolean default false,
	final boolean default false,
	bloqueo boolean default false,
	validacion boolean default false,
	programa_pago boolean default false,
	recepcion_mp boolean default false,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado,
	imagen boolean default false,
	firma boolean default false,
	huella boolean default false,
	receptor boolean default false
);