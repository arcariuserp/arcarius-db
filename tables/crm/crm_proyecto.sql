/*
catalogo de proyectos, el cual para generar controles de compras, gastos, ventas, horas hombres, consumo de materiales, etc.
*/

create table crm_proyecto
(
	id bigserial
		constraint pk_id_crm_proyecto
			primary key,
	descripcion varchar,
	id_crm_proyecto_tipo bigint default 1 not null
		constraint fk_id_crm_proyecto_tipo
			references crm_proyecto_tipo (id),
	id_crm_actividad_estatus bigint
		constraint fk_id_crm_actividad_estatus
			references crm_actividad_estatus (id),
	id_rh_empleado bigint default 1 not null
		constraint fk_id_rh_empleado
			references rh_empleado (id),
	id_crm_prioridad bigint default 1 not null
		constraint fk_id_crm_prioridad
			references crm_prioridad (id),
	fecha_inicial date default CURRENT_DATE,
	fecha_final date default CURRENT_DATE,
	texto text,
	id_cliente bigint
		constraint fk_id_cliente
			references cliente,
	id_cliente_potencial bigint
		constraint fk_id_cliente_potencial
			references cliente_potencial (id) match full,
	id_cc_catalogo bigint
		constraint fk_id_cc_catalogo
			references cc_catalogo (id) match full,
	lunes numeric default 8,
	martes numeric default 8,
	miercoles numeric default 8,
	jueves numeric default 8,
	viernes numeric default 8,
	sabado numeric default 0,
	domingo numeric default 0,
	ubicacion text,
	codigo varchar default ''::character varying,
	id_con_catalogo bigint
		constraint fk_id_con_catalogo
			references con_catalogo (id) match full,
	folio bigint,
	id_doc_estatus bigint default 1
		constraint fk_id_doc_estatus
			references doc_estatus,
	id_doc_tipo bigint
		references doc_tipo (id),
	id_conf_registro_patronal bigint
		references conf_registro_patronal (id)
);