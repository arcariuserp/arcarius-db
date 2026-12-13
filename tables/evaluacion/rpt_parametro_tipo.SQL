/*
    catalogo de configuracion para los tipos de respuesta
    valores:
    1	Texto
    2	Numerico
    3	Fecha
    4	Consulta
    9	Opcion Multiple
    10	Archivo
*/

create table rpt_parametro_tipo
(
	id bigint not null
		constraint pk_id_rpt_parametro_tipo
			primary key,
	descripcion varchar,
	tipo varchar
);
