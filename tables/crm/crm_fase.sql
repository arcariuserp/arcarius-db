/*
    catalogo de fases para oportunidades
	Estas fases estaran agrupadas por crm_fase_clasificacion para poder 
	presentar diferentes grupos de  oportunidades con base en sus fases
+--+-----------+------+-----+-------+
|id|descripcion|avance|orden|color  |
+--+-----------+------+-----+-------+
|1 |Registro   |null  |1    |#1153b4|
|2 |Prospecto  |null  |2    |#bf9900|
|3 |Negociación|null  |3    |#00bf94|
|4 |Cierre     |null  |4    |#15b411|
+--+-----------+------+-----+-------+

*/

create table crm_fase
(
	id bigserial
		primary key,
	descripcion varchar,
	avance numeric,
	orden varchar,
	color varchar default '#1153b4'::character varying,
	id_crm_fase_clasificacion bigint default 1
		references crm_fase_clasificacion (id)
);