/*
    catalogo de periodicidad

+--+-----------+
|id|descripcion|
+--+-----------+
|1 |SEMESTRAL  |
|2 |TRIMESTRAL |
|3 |ANUAL      |
+--+-----------+

*/

create table pe_periodicidad(
	id bigserial primary key,
	descripcion varchar
);