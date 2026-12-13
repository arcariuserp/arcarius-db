/*
Tabla de encabezado de formularios

+--+-----------+-------------+-------+-----------------+-------+-----+------+-------------------------------+
|id|descripcion|estilo       |mensaje|id_rpt_encabezado|funcion|folio|activo|id_frm_encabezado_clasificacion|
+--+-----------+-------------+-------+-----------------+-------+-----+------+-------------------------------+
|1 |Arcarius   |Ningun estilo|       |null             |       |25   |true  |10                             |
|2 |FTP        |Ningun estilo|       |null             |       |4    |true  |11                             |
|3 |Internet   |             |       |null             |       |2    |true  |11                             |
+--+-----------+-------------+-------+-----------------+-------+-----+------+-------------------------------+

*/

create table frm_encabezado
(
	id bigserial
		primary key,
	descripcion varchar,
	estilo text,
	mensaje varchar,
	id_rpt_encabezado bigint
		constraint fk_id_rpt_encabezado
			references rpt_encabezado (id) match full,
	funcion text default ''::text,
	folio bigint not null,
	activo boolean default true,
	id_frm_encabezado_clasificacion bigint not null
		references frm_encabezado_clasificacion (id)
);