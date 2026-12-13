/*
catalogo de privilegios

+--+--------------------------------------------+
|id|descripcion                                 |
+--+--------------------------------------------+
|1 |PERMISO PARA MODIFICAR PRECIO DE VENTA      |
|2 |PERMISO PARA MODIFICAR DESCRIPCION EN VENTAS|
|3 |PESTAÑA DE CORREO                           |
|4 |PESTAÑA DE INFORMACION                      |
|5 |PESTAÑA DE CHAT                             |
|6 |PESTAÑA DE REPORTES                         |
|7 |MUESTRA NOTICIAS EN CONSOLA                 |
+--+--------------------------------------------+

*/

create table rh_privilegio
(
	id bigserial
		constraint pk_id_rh_privilegio
			primary key,
	descripcion varchar
);
