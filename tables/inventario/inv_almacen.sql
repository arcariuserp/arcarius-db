/*
catalogo de almacenes
*/

create table inv_almacen(
	id bigint default nextval('inv_almacen_id_seq'::regclass) not null
		constraint pk_id_inv_almacen
			primary key
		constraint uq_inv_almacen
			unique,
	descripcion varchar(255),
	ubicacion varchar(255),
	id_con_catalogo bigint not null references con_catalogo (id),
	imagen bytea,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint references rh_empleado (id)
);