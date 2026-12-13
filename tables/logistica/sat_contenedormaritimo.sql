/*
    catalogo de contenedor maritimo

    +--+---------------------------------+------+
|id|descripcion                      |codigo|
+--+---------------------------------+------+
|1 |Contenedores refrigerados de 20FT|CM001 |
|2 |Contenedores refrigerados de 40FT|CM002 |
|3 |Contenedores estándar de 8FT     |CM003 |
|4 |Contenedores estándar de 10FT    |CM004 |
|5 |Contenedores estándar de 20FT    |CM005 |
|6 |Contenedores estándar de 40FT    |CM006 |
|7 |Contenedores Open Side           |CM007 |
|8 |Contenedor Isotanque             |CM008 |
|9 |Contenedor flat racks            |CM009 |
+--+---------------------------------+------+

*/

create table sat_contenedormaritimo
(
	id bigserial
		primary key,
	descripcion varchar,
	codigo varchar
);
