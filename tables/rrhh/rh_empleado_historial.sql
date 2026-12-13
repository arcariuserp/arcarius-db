/*
tabla para registrar el historial de los empleados con respecto a alta, baja o reingreso.
*/


create table rh_empleado_historial(
	id bigserial
		constraint pk_id_rh_empleado_historial
			primary key,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	id_rh_historial_tipo bigint
		constraint fk_id_rh_historial_tipo
			references rh_historial_tipo,
	fecha date,
	id_rh_historial_motivo bigint
		constraint fk_id_rh_historial_motivo
			references rh_historial_motivo,
	observaciones text default ''::text,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado,
	id_doc_estatus bigint default 1 not null
);