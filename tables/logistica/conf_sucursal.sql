/*
    catalogo de sucursales
*/

create table conf_sucursal
(
	id bigserial
		primary key,
	descripcion varchar,
	id_conf_empresa bigint default 1
		constraint pk_id_conf_empresa
			references conf_empresa (id),
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado
);
