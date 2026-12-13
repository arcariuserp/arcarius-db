/*
    tabla para guardar los eventos del calendario
*/

create table crm_calendario
(
	id bigserial
		constraint pk_id_crm_calendario
			primary key,
	descripcion varchar,
	fecha_inicial timestamp,
	fecha_final timestamp,
	hora_inicial time,
	hora_final time,
	todo_dia boolean default false,
	id_crm_prioridad bigint
		constraint fk_id_crm_prioridad
			references crm_prioridad (id),
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	texto text,
	id_crm_contacto_tipo bigint default 1 not null
		constraint fk_id_crm_contacto_tipo
			references crm_contacto_tipo (id),
	id_doc_estatus bigint default 1 not null
		constraint fk_id_doc_estatus
			references doc_estatus,
	id_cliente_contacto bigint
		references cliente_contacto
		constraint crm_calendario_id_cliente_contacto_fkey1
			references cliente_contacto,
	id_crm_incidencia bigint
		references crm_incidencia,
	id_crm_actividad bigint
		references crm_actividad
);