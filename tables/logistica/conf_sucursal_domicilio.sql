/*
    catalgo de sucursales de la empresa
*/

create table conf_sucursal_domicilio
(
	id bigserial
		primary key,
	id_conf_sucursal bigint not null
		constraint fk_id_conf_sucursal
			references conf_sucursal (id),
	calle varchar not null,
	colonia varchar not null,
	num_ext varchar,
	num_int varchar,
	cp varchar not null,
	localidad varchar,
	id_municipio bigint
		constraint fk_id_municipio
			references municipio,
	id_localidad bigint
		references localidad (id),
	id_colonia bigint
		references colonia (id),
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado
);