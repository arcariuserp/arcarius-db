/*
	catalogo de tipo de información para los datos o campos dinamicos

	valores:
	1	NUMERICO
	2	TEXTO
	3	FECHA
	4	MULTIOPCION
	5	BUSQUEDA

*/

create table tal_equipo_campo_tipo
(
	id bigint not null
		primary key,
	descripcion varchar
);