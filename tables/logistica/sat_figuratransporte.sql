/*
    catalogo de figuras de transporte

+--+-----------+------+
|id|descripcion|codigo|
+--+-----------+------+
|1 |Operador   |01    |
|2 |Propietario|02    |
|3 |Arrendador |03    |
|4 |Notificado |04    |
+--+-----------+------+

*/

create table sat_figuratransporte
(
	id bigint not null
		primary key,
	descripcion varchar,
	codigo varchar
);