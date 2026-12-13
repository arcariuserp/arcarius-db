/*
 catalogo de tipos de contacto
 +--+-----------+
|id|descripcion|
+--+-----------+
|1 |PRIVADO    |
|2 |PUBLICO    |
+--+-----------+

*/

create table crm_contacto_tipo
(
	id bigserial
		constraint pk_id_crm_contacto_tipo
			primary key,
	descripcion varchar
);
