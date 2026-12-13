/*
Catalogo de puestos de trabajo
este es utilizado para armar el catalogo de empleados
*/

create table rh_puesto(
	id bigint not null constraint pk_id_rh_puesto primary key,
	descripcion varchar not null,
	puesto_unico boolean default false,
	id_rh_puesto_riesgo bigint
		constraint fk_id_rh_puesto_riesgo
			references rh_puesto_riesgo (id) match full,
	costo numeric default 0.00,
	codigo varchar default ''::character varying,
	encargado boolean default false,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado (id)
);