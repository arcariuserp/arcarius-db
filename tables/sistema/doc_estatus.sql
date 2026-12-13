/*
catalogo de estatus que pueden ser utilizados dentro de arcarius y que se configuran de acuerdo a las necesidades de cada clietne o empresa
+--+------------------+-----------------------------------------------------------+----------+--------+-----------+-----+-------+-------+-------------+----------+-----+-------+------------+
|id|descripcion       |observacion                                                |incrementa|solicita|id_anterior|orden|funcion|edicion|mantenimiento|formulario|icono|color  |sys_autoriza|
+--+------------------+-----------------------------------------------------------+----------+--------+-----------+-----+-------+-------+-------------+----------+-----+-------+------------+
|1 |EDICION           |null                                                       |false     |false   |null       |0    |null   |false  |false        |false     |null |#70bbf9|false       |
|2 |APLICADA          |null                                                       |true      |false   |null       |4    |null   |false  |false        |false     |null |#cddc39|false       |
|3 |CANCELADA         |null                                                       |false     |false   |null       |5    |null   |false  |false        |false     |null |#e3165b|false       |
|4 |CONVERTIDA        |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#ffc107|false       |
|5 |PAGADA            |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#00b107|false       |
|6 |DIVIDIDO          |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|7 |INICIADO          |null                                                       |false     |false   |null       |2    |null   |false  |false        |false     |null |#ff794a|false       |
|8 |TERMINADO         |null                                                       |false     |false   |null       |3    |null   |false  |false        |false     |null |#037f4c|false       |
|9 |PRODUCTO TERMINADO|null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|10|LIBERADA          |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#ff9800|false       |
|11|PAGADA PARCIAL    |                                                           |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|12|PRE-CANCELADO     |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|13|APROBADO          |Sistema Autorizacion                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|14|ENTREGADO         |                                                           |false     |false   |null       |100  |null   |false  |false        |false     |null |#E4F527|false       |
|15|CANCELADO         |ESTATUS DE FINANZAS                                        |false     |false   |null       |100  |null   |false  |false        |false     |null |#e3165b|false       |
|16|DEVUELTO          |                                                           |false     |false   |null       |100  |null   |false  |false        |false     |null |#e53bb3|false       |
|17|CONFIRMADO        |                                                           |false     |false   |null       |100  |null   |false  |false        |false     |null |#90f43a|false       |
|18|CONCILIADO        |ESTATUS DE FINANZAS                                        |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|19|APLICADO          |ESTATUS DE FINANZAS                                        |false     |false   |null       |100  |null   |false  |false        |false     |null |#22b24b|false       |
|20|REVISADO          |                                                           |false     |false   |null       |2    |null   |false  |false        |false     |null |#0180B7|false       |
|21|AUTORIZADO        |                                                           |false     |false   |null       |3    |null   |false  |false        |false     |null |#b10099|false       |
|22|SOLICITADO        |                                                           |false     |false   |null       |1    |null   |false  |false        |false     |null |#ff5722|false       |
|23|ABIERTO           |                                                           |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|24|CERRADO           |                                                           |false     |false   |null       |4    |null   |false  |false        |false     |null |#0180b7|false       |
|25|SUSPENDIDO        |                                                           |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|26|IMPORTADO         |VENTA X XML                                                |false     |false   |null       |200  |null   |false  |false        |false     |null |#0180B7|false       |
|27|AUTORIZA PAGO     |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|28|RECIBIDO          |null                                                       |false     |false   |21         |100  |null   |false  |false        |false     |null |#516e2f|false       |
|29|RECHAZAR          |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#e9048d|false       |
|30|SALDOS            |Documentos Saldos Anteriores                               |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|31|ESPERA RESPUESTA  |                                                           |false     |false   |null       |100  |null   |false  |false        |false     |null |#dc3545|false       |
|32|PROCESADO         |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#4caf50|false       |
|33|PAGADA MANUAL     |Se utiliza para Pagar un Documento que no paso por Finanzas|false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|34|ESCALADO          |                                                           |false     |false   |null       |100  |null   |false  |true         |false     |null |#1201b7|false       |
|35|GENERADO          |FORMULARIOS                                                |false     |false   |null       |1    |null   |false  |false        |true      |null |#0180b7|false       |
|36|EN REVISION       |FORMULARIOS                                                |false     |false   |35         |2    |null   |false  |false        |true      |null |#84b6f3|false       |
|37|AUTORIZADO        |FORMULARIOS                                                |false     |false   |36         |3    |null   |false  |false        |true      |null |#77dd77|false       |
|38|PROCESADO         |FORMULARIOS                                                |false     |false   |37         |4    |null   |false  |false        |true      |null |#c6c7c9|false       |
|39|RECHAZADO         |FORMULARIOS                                                |false     |false   |null       |5    |null   |false  |false        |true      |null |#ff6860|false       |
|40|EN ESPERA         |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|41|AGRUPADO          |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|42|DISTRIBUIDO       |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#b75b01|false       |
|43|SOLUCIONADA       |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|44|VERIFICADO        |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|45|ENVIADO           |FORMULARIOS                                                |false     |false   |null       |100  |null   |false  |false        |true      |null |#fdcae1|false       |
|46|EN STOCK          |                                                           |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|47|GANADO            |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|48|DISPONIBLE        |null                                                       |false     |false   |null       |48   |null   |false  |false        |false     |null |#0180B7|false       |
|49|POR HACER         |null                                                       |false     |false   |null       |1    |null   |false  |false        |false     |null |#1f88e5|false       |
|50|COTIZADO          |null                                                       |false     |false   |null       |1    |null   |false  |false        |false     |null |#1f88e5|false       |
|51|SUBCONTRATADO     |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#0180B7|false       |
|52|NOTIFICADO        |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#4d841d|false       |
|53|SERVICIO ACEPTADO |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#e3bd16|false       |
|54|ACTIVADO          |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#b6f36f|false       |
|55|DESACTIVADO       |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#f0675d|false       |
|56|EN DESARROLLO     |null                                                       |false     |false   |null       |100  |null   |false  |false        |false     |null |#f0675d|false       |
+--+------------------+-----------------------------------------------------------+----------+--------+-----------+-----+-------+-------+-------------+----------+-----+-------+------------+

*/


create table doc_estatus
(
	id bigint not null
		primary key,
	descripcion varchar(25) not null,
	observacion varchar,
	incrementa boolean default false not null,
	solicita boolean default false,
	id_anterior bigint
		constraint fk_id_anterior
			references doc_estatus match full,
	orden integer default 100,
	funcion text,
	edicion boolean default false,
	mantenimiento boolean default false,
	formulario boolean default false,
	icono varchar,
	color varchar default '#0180B7'::character varying,
	sys_autoriza boolean default false
);