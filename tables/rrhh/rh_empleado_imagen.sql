/*
tabla para almacenar archivos que forman parte del expediente del empleado pero que no estan organizados por checklist
En otra palabras, son archivos genericos que forman el expediente o lo complementan.
*/

create table rh_empleado_imagen
(
	id bigserial
		constraint pk_id_rh_empleado_imagen
			primary key,
	id_rh_empleado bigint not null
		constraint fk_rh_empleado
			references rh_empleado (id),
	descripcion varchar,
	imagen bytea,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado (id),
	tumbnail bytea
);