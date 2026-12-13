/*
    tabla de información de los domicilios que corresponde a los clientes
*/

create table cliente_domicilio
(
	id bigserial
		constraint pk_id_cliente_domicilio
			primary key,
	id_cliente bigint not null
		constraint fk_id_cliente
			references cliente,
	calle varchar not null,
	colonia varchar,
	num_ext varchar,
	num_int varchar,
	id_municipio bigint
		constraint fk_id_municipio
			references municipio,
	cp varchar not null,
	nombre varchar not null,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	localidad varchar,
	id_localidad bigint
		references localidad (id),
	id_colonia bigint
		references colonia (id),
	id_estado bigint
		references estado,
	pais varchar,
	correo varchar,
	fiscal boolean default true,
	centrotrabajo boolean default false
);