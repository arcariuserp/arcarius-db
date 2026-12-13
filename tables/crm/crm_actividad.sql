/*
    tabla para registro del actividades del modulo de crm.
    Las actividades e incidencias forman parte del modulo de productividad.
    Estas actividades se pueden compartir con otros usuarios, crear sub tareas, tener archivos por actividad, etc.
    fechas de vencimiento, 
*/

create table crm_actividad
(
	id bigserial
		constraint pk_id_crm_actividad
			primary key,
	descripcion varchar,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	id_crm_prioridad bigint
		constraint fk_id_crm_prioridad
			references crm_prioridad (id),
	id_crm_actividad_estatus bigint
		constraint fk_id_crm_actividad_estatus
			references crm_actividad_estatus (id),
	id_crm_actividad_tipo bigint
		constraint fk_id_crm_actividad_tipo
			references crm_actividad_tipo (id),
	fecha_inicial date,
	fecha_final date,
	hora_inicial time,
	hora_final time,
	dia_mes integer,
	lunes boolean,
	martes boolean,
	miercoles boolean,
	jueves boolean,
	viernes boolean,
	sabado boolean,
	domingo boolean,
	texto text,
	dias_cliente integer,
	id_cliente_distribucion bigint
		constraint fk_id_cliente_distribucion
			references cliente_distribucion (id),
	id_proveedor_distribucion bigint
		constraint fk_id_proveedor_distribucion
			references proveedor_distribucion (id),
	id_rh_empleado_distribucion bigint
		constraint fk_id_rh_empleado_distribucion
			references rh_empleado_distribucion (id),
	presupuesto numeric default 0,
	id_cliente_contacto bigint
		constraint fk_id_cliente_contacto
			references cliente_contacto match full,
	id_cliente bigint
		constraint fk_id_cliente
			references cliente match full,
	id_doc_venta_encabezado bigint
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado match full,
	id_crm_actividad_clasifica bigint
		constraint fk_id_crm_actividad_clasifica
			references crm_actividad_clasifica (id),
	id_doc_estatus bigint default 49 not null
		references doc_estatus
		constraint fk_id_doc_estatus
			references doc_estatus,
	id_crm_actividad_grupo bigint
		references crm_actividad_grupo (id)
		constraint crm_actividad_id_crm_actividad_grupo_fkey1
			references crm_actividad_grupo (id),
	id_crm_etiqueta bigint
		references crm_etiqueta (id)
		constraint crm_actividad_id_crm_etiqueta_fkey1
			references crm_etiqueta (id)
);