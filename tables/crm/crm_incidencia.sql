/*
tabla para guardar las incidencias de los clientes, contactos, proveedores, empleados, alumnos, pacientes y socios del club, etc
por ejemplo, dar seguimiento o soporte tecnico a clientes por medio de ticket

*/

create table crm_incidencia
(
	id bigserial
		constraint pk_id_crm_incidencia
			primary key,
	descripcion varchar,
	fecha timestamp default now() not null,
	hora time,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	id_cliente bigint
		constraint fk_id_cliente
			references cliente,
	reportante varchar,
	problema text,
	solucion text,
	id_crm_prioridad bigint
		constraint fk_id_crm_prioridad
			references crm_prioridad,
	id_crm_incidencia_estatus bigint
		constraint fk_id_crm_incidencia_estatus
			references crm_incidencia_estatus (id),
	id_crm_incidencia_clasifica bigint
		constraint fk_id_crm_incidencia_clasifica
			references crm_incidencia_clasifica (id),
	id_rh_departamento bigint
		constraint fk_id_rh_departamento
			references rh_departamento (id),
	cobrar boolean default false,
	observaciones varchar,
	facturado boolean default false,
	id_cliente_domicilio bigint
		constraint fk_id_cliente_domicilio
			references cliente_domicilio,
	id_cliente_contacto bigint
		constraint fk_id_cliente_contacto
			references cliente_contacto match full,
	id_proveedor bigint
		constraint fk_id_proveedor
			references proveedor match full,
	id_pe_alumno bigint
		constraint fk_id_pe_alumno
			references pe_alumno (id) match full,
	id_clb_membresia bigint
		constraint fk_id_clb_membresia
			references clb_membresia (id) match full,
	id_empleado bigint
		constraint fk_id_empleado
			references rh_empleado match full,
	avance numeric default 0.00,
	telefono varchar,
	localizacion varchar,
	id_doc_estatus bigint default 28
		constraint fk_id_doc_estatus
			references doc_estatus,
	id_hos_paciente bigint
		constraint fk_id_hos_paciente
			references hos_paciente (id),
	id_crm_proyecto bigint
		references crm_proyecto,
	id_crm_etiqueta bigint
		references crm_etiqueta,
	referencia varchar default ''::character varying
);