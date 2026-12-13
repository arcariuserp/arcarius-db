/*
Listdo de checklist para organizacion de informacion de documentos de empleados.
El checklist es un listado de documentos que deben formar el expediente de los empleados y se tiene un control sobre los documentos faltantes o por entregar.
Objetivo tener control sobre expedientes completos con documentación de los empleados

+--+---------------------------------------------------+
|id|descripcion                                        |
+--+---------------------------------------------------+
|1 |DOCUMENTOS PARA CONTRATACIÓN                       |
|3 |DOCUMENTOS INTEGRADOS A EXPEDIENTE (NO CONTROLADOS)|
|2 |DOCUMENTOS -SISTEMA DE GESTIÓN DE CALIDAD          |
+--+---------------------------------------------------+

*/


create table rh_checklist
(
	id bigserial
		primary key,
	descripcion varchar
);