/*
tabla para crear las firmas de correo o el cuerpo de los correos cuando se envia una factura, orden de compra, requisición, etc.

+---+--------------+-----------+-----------+---------------------------------------------------------------------------------------------------------------------+
|id |id_rh_empleado|id_doc_tipo|descripcion|firma                                                                                                                |
+---+--------------+-----------+-----------+---------------------------------------------------------------------------------------------------------------------+
|910|35            |1048       |proyectos  |<html>                                                                                                               |
|   |              |           |           |<head>                                                                                                               |
|   |              |           |           |</head>                                                                                                              |
|   |              |           |           |<body>                                                                                                               |
|   |              |           |           |<p style="margin-top: 0">                                                                                            |
|   |              |           |           |Saludos                                                                                                              |
|   |              |           |           |</p>                                                                                                                 |
|   |              |           |           |</body>                                                                                                              |
|   |              |           |           |</html>                                                                                                              |
|911|37            |1048       |proyectos  |<html>                                                                                                               |
|   |              |           |           |<head>                                                                                                               |
|   |              |           |           |</head>                                                                                                              |
|   |              |           |           |<body>                                                                                                               |
|   |              |           |           |<p style="margin-top: 0">                                                                                            |
|   |              |           |           |Saludos                                                                                                              |
|   |              |           |           |</p>                                                                                                                 |
|   |              |           |           |</body>                                                                                                              |
|   |              |           |           |</html>                                                                                                              |
|901|26            |1007       |OCompra    |<html>                                                                                                               |
|   |              |           |           |<head>                                                                                                               |
|   |              |           |           |</head>                                                                                                              |
|   |              |           |           |<body>                                                                                                               |
|   |              |           |           |<p style="margin-top: 0">                                                                                            |
|   |              |           |           |saludos                                                                                                              |
|   |              |           |           |</p>                                                                                                                 |
|   |              |           |           |</body>                                                                                                              |
|   |              |           |           |</html>                                                                                                              |
+---+--------------+-----------+-----------+---------------------------------------------------------------------------------------------------------------------+

*/

create table rh_empleado_firma(
	id bigserial primary key,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado (id) match full,
	id_doc_tipo bigint
		constraint fk_id_doc_tipo
			references doc_tipo (id) match full,
	descripcion varchar,
	firma text
);