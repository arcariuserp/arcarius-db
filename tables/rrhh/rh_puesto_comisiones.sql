/*
Tabla de referencia para determinar que comisiones tiene un puesto con respecto al catalogo de productos.
*/

create table rh_puesto_comisiones(
	id bigserial primary key,
	id_rh_puesto bigint not null references rh_puesto,
	id_inv_catalogo bigint not null references inv_catalogo (id),
	formula text,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint not null references rh_empleado (id)
);