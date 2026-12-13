/*
Catalogo de periodos, dejaremos por default un periodo unico para los grados que no tengan periodos

+--+-----------+-----+
|id|descripcion|orden|
+--+-----------+-----+
|1 |Grado Unico|1    |
+--+-----------+-----+

*/

create table pe_periodo(
	id bigserial primary key,
	descripcion varchar constraint uq_pe_periodo_descripcion unique,
	orden integer
);