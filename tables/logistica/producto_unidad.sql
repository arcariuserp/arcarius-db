/*
    catalogo de unidades de medida de arcarius
    esta se relacionan con unidades del SAT
*/

create table producto_unidad
(
	id integer default nextval('producto_unidad_id_seq'::regclass) not null
		primary key,
	descripcion varchar(200),
	unidades numeric default 0,
	id_producto_unidad bigint
		constraint fk_id_producto_unidad
			references producto_unidad match full,
	observacion varchar,
	id_sat_claveunidad bigint
		constraint fk_id_sat_claveunidad
			references sat_claveunidad (id) match full,
	id_sat_unidadaduana bigint
		constraint fk_id_sat_unidadaduana
			references sat_unidadaduana (id),
	largo numeric default 0.0,
	ancho numeric default 0.0,
	alto numeric default 0.0,
	peso numeric default 0.0,
	volumen numeric default 0.0,
	id_producto_unidad_volumen bigint
		references producto_unidad
);