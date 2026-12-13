/*
tabla referencia para determinar a que catalogo o clasificaciones o familias puede pertener un determinado producto.
*/

create table inv_producto_catalogo(
	id bigserial primary key,
	id_inv_producto bigint not null references inv_producto (id) match full,
	id_inv_catalogo bigint not null references inv_catalogo (id) match full
);