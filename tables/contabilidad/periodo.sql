/*
catalogo de peridos mensuales.

+--+-----------+-----------+-----------------+--------------------+
|id|descripcion|abreviatura|trimestre        |cuatrimestre        |
+--+-----------+-----------+-----------------+--------------------+
|1 |ENERO      |Ene        |Primer Trimestre |Primer Cuatrimestre |
|2 |FEBRERO    |Feb        |Primer Trimestre |Primer Cuatrimestre |
|3 |MARZO      |Mar        |Primer Trimestre |Primer Cuatrimestre |
|4 |ABRIL      |Abr        |Segundo Trimestre|Primer Cuatrimestre |
|5 |MAYO       |May        |Segundo Trimestre|Segundo Cuatrimestre|
|6 |JUNIO      |Jun        |Segundo Trimestre|Segundo Cuatrimestre|
|7 |JULIO      |Jul        |Tercer Trimestre |Segundo Cuatrimestre|
|8 |AGOSTO     |Ago        |Tercer Trimestre |Segundo Cuatrimestre|
|9 |SEPTIEMBRE |Sep        |Tercer Trimestre |Tercer Cuatrimestre |
|10|OCTUBRE    |Oct        |Cuarto Trimestre |Tercer Cuatrimestre |
|11|NOVIEMBRE  |Nov        |Cuarto Trimestre |Tercer Cuatrimestre |
|12|DICIEMBRE  |Dic        |Cuarto Trimestre |Tercer Cuatrimestre |
|13|AJUSTE     |Ajuste     |null             |null                |
|14|CIERRE     |Cierre     |null             |null                |
+--+-----------+-----------+-----------------+--------------------+

*/

create table periodo
(
	id integer not null
		primary key,
	descripcion varchar,
	abreviatura varchar,
	trimestre varchar,
	cuatrimestre varchar
);