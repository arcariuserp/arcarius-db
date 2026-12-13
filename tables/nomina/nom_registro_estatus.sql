/*
tabla identificar los tipo de incidencias.
Se relacionan con percepciones o deducciones de nomina para poder hacer relaciones de descuentos o 
pagos de nomina dependiendo del tipo de incidencia que se registre en el sistema.

+--+--------------------------+-----------+----------------------+-----------------+----------------+
|id|descripcion               |incapacidad|id_sat_tipoincapacidad|id_nom_percepcion|id_nom_deduccion|
+--+--------------------------+-----------+----------------------+-----------------+----------------+
|1 |ASISTENCIA NORMAL         |false      |null                  |null             |null            |
|2 |ENFERMEDAD EN GENERAL     |true       |2                     |18               |2               |
|3 |MATERNIDAD                |true       |3                     |null             |null            |
|4 |RIESGO DE TRABAJO         |true       |1                     |null             |null            |
|5 |PERMISO SIN GOCE DE SUELDO|false      |null                  |null             |null            |
|6 |CAMBIO DIA DE DESCANSO    |false      |null                  |null             |null            |
|7 |FALTA INJUSTIFICADA       |false      |null                  |null             |null            |
|8 |DIA FESTIVO TRABAJADO     |false      |null                  |null             |null            |
|9 |DESCANSO                  |false      |null                  |null             |null            |
|10|VACACIONES                |false      |null                  |null             |null            |
|11|INCAPACIDAD               |false      |null                  |null             |null            |
|12|DESCANSO PAGADO           |false      |null                  |null             |null            |
|13|DIA FESTIVO               |false      |null                  |null             |null            |
+--+--------------------------+-----------+----------------------+-----------------+----------------+

*/


create table nom_registro_estatus
(
	id bigint default nextval('nom_registro_estatus_id_seq'::regclass) not null
		constraint pk_id_nom_registro_estatus
			primary key,
	descripcion varchar,
	incapacidad boolean default false,
	id_sat_tipoincapacidad bigint
		constraint fk_id_sat_tipoincapacidad
			references sat_tipoincapacidad (id) match full,
	id_nom_percepcion bigint
		constraint fk_id_nom_percepcion
			references nom_percepcion (id) match full,
	id_nom_deduccion bigint
		constraint fk_id_nom_deduccion
			references nom_deduccion (id) match full
);