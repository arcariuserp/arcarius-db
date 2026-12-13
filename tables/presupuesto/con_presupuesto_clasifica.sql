/*
    catalogo de clasificacion de presupuesto
+--+--------+-----------+-----+-------+
|id|id_padre|descripcion|final|ingreso|
+--+--------+-----------+-----+-------+
|1 |null    |Generico   |true |false  |
+--+--------+-----------+-----+-------+

*/

create table con_presupuesto_clasifica(
	id bigserial primary key,
	id_padre bigint  references con_presupuesto_clasifica match full,
	descripcion varchar,
	final boolean default true,
	ingreso boolean default false
);