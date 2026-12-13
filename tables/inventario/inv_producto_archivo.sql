/*
    catÃ¡logo de imÃ¡genes y archivos visuales asociados a productos.
*/

create table inv_producto_archivo(
	id bigserial		primary key,
	id_inv_producto bigint
		constraint fk_id_inv_producto
			references inv_producto (id),
	nombre varchar,
	archivo bytea,
	tumbnail bytea
);
