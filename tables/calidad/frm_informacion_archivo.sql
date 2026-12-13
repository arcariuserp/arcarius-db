/*
tabla para almacenar los archivos relacionados con los formularios.
*/

create table frm_informacion_archivo(
	id bigserial
		primary key,
	id_frm_informacion bigint not null
		constraint fk_id_frm_informacion
			references frm_informacion (id),
	nombre varchar,
	imagen bytea,
	tumbnail bytea
);