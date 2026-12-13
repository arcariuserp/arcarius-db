/*
catalogo de lineas de produccion

+--+----------------+--------------+-----+-------+--------------+-----+-------------+
|id|descripcion     |id_inv_almacen|costo|color  |predeterminado|orden|id_prd_lineas|
+--+----------------+--------------+-----+-------+--------------+-----+-------------+
|1 |Linea de Corte  |1             |true |#E63946|true          |1    |2            |
|2 |Linea de Costura|1             |true |#A8DADC|true          |2    |3            |
|3 |Linea de Empaque|1             |true |#457B9D|false         |3    |4            |
|4 |Linea de Calidad|1             |false|#1D3557|false         |4    |null         |
+--+----------------+--------------+-----+-------+--------------+-----+-------------+

*/

create table prd_lineas(
	id bigint default nextval('prd_lineas_id_seq'::regclass) not null
		constraint prd_lineas_new_pkey
			primary key,
	descripcion varchar,
	id_inv_almacen bigint not null
		constraint fk_id_inv_almacen
			references inv_almacen match full,
	costo boolean default true,
	color varchar,
	predeterminado boolean default false,
	orden varchar,
	id_prd_lineas bigint
		constraint fk_id_prd_lineas
			references prd_lineas
);