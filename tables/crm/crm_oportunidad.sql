/*
tabal de seguimiento de oportunidades de venta
*/

create table crm_oportunidad
(
	id bigserial
		primary key,
	id_cliente_contacto bigint not null
		constraint fk_id_cliente_contacto
			references cliente_contacto (id),
	id_doc_estatus bigint not null
		constraint fk_id_doc_estatus
			references doc_estatus (id),
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado (id),
	id_crm_interes bigint not null
		constraint fk_id_crm_interes
			references crm_interes (id),
	id_crm_objetivo bigint not null
		constraint fk_id_crm_objetivo
			references crm_objetivo (id),
	id_cliente_origen bigint not null
		constraint fk_id_cliente_origen
			references cliente_origen (id),
	nombre varchar,
	folio bigint,
	fecha_inicio date,
	fecha_final date,
	importe numeric,
	ganancia numeric,
	id_doc_venta_encabezado bigint
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado (id),
	id_rh_empleado_registro bigint
		references rh_empleado (id),
	registro timestamp default now(),
	id_fin_moneda bigint not null
		references fin_moneda (id),
	avance numeric default 0
		constraint crm_oportunidad_avance_check
			check ((avance >= (0)::numeric) AND (avance <= (100)::numeric)),
	competencia varchar,
	id_crm_fase bigint
		references crm_fase (id)
);
