/*
    tabala de parametros de los reportes, cada parametro tiene un encabezado que contiene la información general del reporte y un detalle que contiene la información específica del reporte.
    la columna consulta almacena posible query para mostrar los datos del parametro, que siempre devovler ID y DESCRIPCION
*/

create table rpt_parametro(
	id bigint not null constraint pk_id_rpt_parametro primary key,
	id_rpt_encabezado bigint not null constraint fk_id_rpt_encabezado references rpt_encabezado match full,
	descripcion varchar,
	id_rpt_parametro_tipo bigint constraint fk_id_rpt_parametro_tipo references rpt_parametro_tipo (id) match full,
	variable varchar,
	consulta varchar,
	columna varchar,
	tabla varchar,
	condicion varchar,
	componente varchar
);