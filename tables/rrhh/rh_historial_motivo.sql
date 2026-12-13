/*
catalogo de motivos de alta, baja o reingreso de los empleados

+--+---------------------+-------+------+
|id|descripcion          |ingreso|codigo|
+--+---------------------+-------+------+
|1 |CONTRATACION         |true   |      |
|2 |SEPARACION VOLUNTARIA|false  |2     |
|3 |OTRA                 |false  |6     |
|4 |ABANDONO DE TRABAJO  |false  |3     |
|5 |AUSENTISMO           |false  |7     |
|6 |TERMINO DE CONTRATO  |false  |1     |
|7 |JUBILACION           |false  |9     |
|8 |RESCISION DE CONTRATO|false  |8     |
+--+---------------------+-------+------+

*/


create table rh_historial_motivo(
	id bigserial
		constraint pk_id_rh_historial_motivo
			primary key,
	descripcion varchar,
	ingreso boolean default false,
	codigo varchar default ''::character varying
);