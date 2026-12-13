/*
    tabla de encabezado de ventas
*/

create table doc_venta_encabezado
(
	id bigint not null
		primary key,
	id_cliente bigint not null
		constraint fk_id_cliente
			references cliente (id),
	id_doc_tipo bigint not null
		constraint fk_id_doc_tipo
			references doc_tipo (id),
	fecha timestamp not null,
	dias integer default 0 not null,
	observaciones varchar default ''::character varying,
	domicilio varchar(255) default ''::character varying,
	referencia varchar(255) default ''::character varying not null,
	folio bigint,
	id_doc_venta_referencia bigint
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado,
	folio_referencia bigint,
	id_doc_estatus bigint default 1 not null
		constraint id_doc_estatus
			references doc_estatus (id),
	id_inv_almacen bigint
		constraint fk_id_inv_almacen
			references inv_almacen (id),
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado (id),
	hora_inicio time,
	hora_fin time,
	id_con_poliza_encabezado bigint
		constraint fk_id_con_poliza_encabezado
			references con_poliza_encabezado (id),
	id_cliente_sucursal bigint
		constraint fk_id_cliente_sucursal
			references cliente_sucursal (id),
	descuento numeric default 0,
	id_prd_lineas bigint
		constraint fk_id_prd_lineas
			references prd_lineas (id) match full,
	id_doc_mesa bigint
		constraint fk_id_doc_mesa
			references doc_mesa (id),
	cantidad integer,
	id_cliente_domicilio bigint
		constraint fk_id_cliente_domicilio
			references cliente_domicilio (id),
	propina numeric default 0,
	divide boolean default false not null,
	id_pe_alumno bigint,
	id_doc_corte_caja bigint
		constraint fk_id_doc_corte_caja
			references doc_corte_caja (id),
	id_fin_moneda bigint default 101 not null
		constraint fk_id_fin_moneda
			references fin_moneda (id),
	tc_general numeric default 1.00,
	comentarios varchar,
	id_doc_estatus2 bigint
		constraint fk_id_doc_estatus2
			references doc_estatus2 (id),
	id_doc_venta_extra bigint
		constraint fk_id_doc_venta_extra
			references doc_venta_extra (id),
	id_doc_tipo_comprobante_sat bigint
		constraint fk_id_doc_tipo_comprobante_sat
			references doc_tipo_comprobante_sat (id),
	motivodescuento varchar,
	id_inv_promocion bigint
		constraint fk_id_inv_promocion
			references inv_promocion (id),
	ordencompra varchar default ''::character varying not null,
	id_cliente_banco bigint
		constraint fk_id_cliente_banco
			references cliente_banco (id),
	id_doc_cobro bigint
		constraint pk_id_doc_cobro
			references doc_cobro (id),
	id_doc_cobro_tipo bigint
		constraint fk_id_doc_cobro_tipo
			references doc_cobro_tipo (id),
	parcialidad boolean default false,
	puertoexporta varchar,
	puertodescarga varchar,
	viaembarque varchar,
	transportista varchar,
	termimoventa varchar,
	terminopago varchar,
	observacion_a varchar,
	observacion_b varchar,
	extra varchar,
	id_doc_venta_encabezado bigint
		constraint fk_id_doc_venta_encabezado2
			references doc_venta_encabezado,
	id_pe_inscripcion bigint
		constraint fk_id_pe_inscripcion
			references pe_inscripcion (id),
	id_cliente_contacto bigint
		constraint fk_id_cliente_contacto
			references cliente_contacto (id),
	id_hos_paciente bigint,
	id_hos_admision bigint,
	id_doc_venta_referencia2 bigint
		constraint fk_id_doc_venta_referencia2
			references doc_venta_encabezado,
	id_clb_membresia bigint
		constraint fk_id_clb_membresia
			references clb_membresia (id),
	deducible numeric default 0 not null,
	coaseguro numeric default 0 not null,
	otros numeric default 0 not null,
	id_hot_admision bigint
		constraint fk_id_hot_admision
			references hot_admision (id),
	correo varchar,
	id_crm_proyecto bigint
		constraint fk_id_crm_proyecto
			references crm_proyecto match full,
	id_crm_proyecto_tarea bigint
		constraint fk_id_crm_proyecto_tarea
			references crm_proyecto_tarea (id) match full,
	id_crm_contacto bigint
		constraint fk_id_crm_contacto
			references crm_contacto (id) match full,
	id_doc_tipo_clasifica bigint default 1
		constraint fk_id_doc_tipo_clasifica
			references doc_tipo_clasifica (id) match full,
	plazo numeric default 0,
	id_periodicidad bigint
		constraint fk_id_periodicidad
			references periodicidad (id) match full,
	id_cliente_potencial bigint
		constraint fk_id_cliente_potencial
			references cliente_potencial (id) match full,
	id_rh_empleado2 bigint
		constraint fk_id_rh_empleado2
			references rh_empleado (id) match full,
	numerico1 numeric default 0,
	numerico2 numeric default 0,
	numerico3 numeric default 0,
	numerico4 numeric default 0,
	fecha_entrega date,
	id_doc_venta_afecta bigint
		constraint uk_id_doc_venta_afecta
			unique
		constraint fk_id_doc_venta_afecta
			references doc_venta_encabezado match full,
	id_crm_oportunidad bigint
		constraint fk_id_crm_oportunidad
			references crm_oportunidad (id),
	afecta_stock boolean default true,
	id_cc_lista bigint
		constraint fk_id_cc_lista
			references cc_lista (id),
	facturable boolean default false,
	id_sys_usuario_domicilio bigint
		references sys_usuario_domicilio (id),
	id_cliente_sunat bigint
		references cliente_sunat (id),
	id_doc_venta_clasificador bigint
		references doc_venta_clasificador (id),
	afectacion date default CURRENT_DATE,
	clue varchar default ''::character varying,
	domicilio_entrega text default ''::text,
	id_cliente_domicilio_sucursal bigint
		references cliente_domicilio (id),
	recepcion_observacion text default ''::text,
	recepcion_folio varchar default ''::character varying,
	recepcion_fecha date
);