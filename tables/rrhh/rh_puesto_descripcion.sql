/*
Desccripcion de los puestos de trabajo
+--+----------------------------+----------------------------+
|id|titulo                      |descripcion                 |
+--+----------------------------+----------------------------+
|1 |FUNCIONES                   |GENERALES                   |
|2 |FUNCIONES                   |ESPECIFICAS                 |
|3 |CONOCIMIENTO Y APTITUD      |ESCOLARIDAD                 |
|4 |CONOCIMIENTO Y APTITUD      |DESTREZA Y HABILIDAD        |
|5 |CONOCIMIENTO Y APTITUD      |CRITERIO E INICIATIVA       |
|6 |CONOCIMIENTO Y APTITUD      |EXPERIENCIA                 |
|7 |RESPONSABILIDADES           |IMPORTANCIA DE LA FUNCION   |
|8 |RESPONSABILIDADES           |CADENA DE MANDO             |
|9 |RESPONSABILIDADES           |COORDINACION Y SUPERVISION  |
|10|RESPONSABILIDADES           |ECONOMICA                   |
|11|RESPONSABILIDADES           |POR RELACIONES              |
|12|RESPONSABILIDADES           |POR SEGURIDAD A OTROS       |
|13|RESPONSABILIDADES           |POR INFORMACION CONFIDENCIAL|
|14|ESFUERZO                    |ESFUERZO MENTAL             |
|15|ESFUERZO                    |ESFUERZO FISICO             |
|16|ESFUERZO                    |PRESION DE TIEMPO           |
|17|CONDICIONES                 |RIESGO                      |
|18|CONDICIONES                 |AMBIENTE                    |
|19|CONDICIONES                 |HORARIO                     |
|20|COMPETITIVIDAD EN EL MERCADO|DESCRIPCION                 |
+--+----------------------------+----------------------------+

*/

create table rh_puesto_descripcion(
	id bigserial
		primary key,
	titulo varchar,
	descripcion varchar
);