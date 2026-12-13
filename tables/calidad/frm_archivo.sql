/*
tabla de archivos para los formularios.
*/

create table frm_archivo
(
	id bigserial
		primary key,
	archivo json,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado (id),
	id_frm_informacion bigint
		references frm_informacion (id),
	tumbnail bytea
);