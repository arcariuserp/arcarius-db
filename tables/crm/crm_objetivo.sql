/*
tabla de objetivos de ventas

+--+--------------------------------+
|id|descripcion                     |
+--+--------------------------------+
|1 |Ventas propias de la empresa    |
|2 |Comercializar nuestros productos|
|3 |Fabricantes o Ensambladores     |
+--+--------------------------------+

*/

create table crm_objetivo
(
	id bigserial
		primary key,
	descripcion varchar
);