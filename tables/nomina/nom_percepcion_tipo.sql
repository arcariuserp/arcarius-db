/*
catalogo de tipo de percepciones
+--+----------------------------------------------------------------------------------------------------------------------------------------------------------+------+
|id|descripcion                                                                                                                                               |codigo|
+--+----------------------------------------------------------------------------------------------------------------------------------------------------------+------+
|1 |Sueldos, Salarios Rayas y Jornales                                                                                                                        |001   |
|2 |Gratificación Anual (Aguinaldo)                                                                                                                           |002   |
|3 |Participación de los Trabajadores en las Utilidades PTU                                                                                                   |003   |
|4 |Reembolso de Gastos Médicos Dentales y Hospitalarios                                                                                                      |004   |
|5 |Fondo de Ahorro                                                                                                                                           |005   |
|6 |Caja de ahorro                                                                                                                                            |006   |
|7 |(Obsoleto)Vales                                                                                                                                           |007   |
|8 |(Obsoleto)Ayudas                                                                                                                                          |008   |
|9 |Contribuciones a Cargo del Trabajador Pagadas por el Patrón                                                                                               |009   |
|10|Premios por puntualidad                                                                                                                                   |010   |
|11|Prima de Seguro de vida                                                                                                                                   |011   |
|12|Seguro de Gastos Medicos Mayores                                                                                                                          |012   |
|13|Cuotas Sindicales Pagadas por el Patrón                                                                                                                   |013   |
|14|Subsidios por incapacidad                                                                                                                                 |014   |
|15|Becas para trabajadores y/o hijos                                                                                                                         |015   |
|16|(Obsoleto)Otros                                                                                                                                           |016   |
|17|(Obsoleto)Subsidio para el empleo                                                                                                                         |017   |
|18|(Obsoleto)Fomento al primer empleo                                                                                                                        |018   |
|19|Horas extra                                                                                                                                               |019   |
|20|Prima dominical                                                                                                                                           |020   |
|21|Prima vacacional                                                                                                                                          |021   |
|22|Prima por antigüedad                                                                                                                                      |022   |
|23|Pagos por separación                                                                                                                                      |023   |
|24|Seguro de retiro                                                                                                                                          |024   |
|25|Indeminizaciones                                                                                                                                          |025   |
|26|Reembolso por funeral                                                                                                                                     |026   |
|27|Cuotas de seguridad social pagadas por el patrón                                                                                                          |027   |
|28|Comisiones                                                                                                                                                |028   |
|29|Vales de despensa                                                                                                                                         |029   |
|30|Vales de restaurante                                                                                                                                      |030   |
|31|Vales de gasolina                                                                                                                                         |031   |
|32|Vales de ropa                                                                                                                                             |032   |
|33|Ayuda para renta                                                                                                                                          |033   |
|34|Ayuda para artículos escolares                                                                                                                            |034   |
|35|Ayuda para anteojos                                                                                                                                       |035   |
|36|Ayuda para transporte                                                                                                                                     |036   |
|37|Ayuda para gastos de funeral                                                                                                                              |037   |
|38|Otros ingresos por salarios                                                                                                                               |038   |
|39|Jubilaciones, pensiones o haberes de retiro                                                                                                               |039   |
|40|Jubilaciones, pensiones o haberes de retiro en parcialidades                                                                                              |044   |
|41|Ingresos en acciones o títulos valor que representan bienes                                                                                               |045   |
|42|Ingresos asimilados a salarios                                                                                                                            |046   |
|43|Alimentación                                                                                                                                              |047   |
|44|Habitación                                                                                                                                                |048   |
|45|Premios por asistencia                                                                                                                                    |049   |
|46|Viáticos                                                                                                                                                  |050   |
|47|Pagos por gratificaciones, primas, compensaciones, recompensas u otros a extrabajadores derivados de jubilación en parcialidades                          |051   |
|48|Pagos que se realicen a extrabajadores que obtengan una jubilación en parcialidades derivados de la ejecución de resoluciones judicial o de un laudo      |052   |
|49|Pagos que se realicen a extrabajadores que obtengan una jubilación en una sola exhibición derivados de la ejecución de resoluciones judicial o de un laudo|053   |
|50|Días de descanso laborados                                                                                                                                |054   |
|51|Días de descanso obligatorios laborados                                                                                                                   |055   |
+--+----------------------------------------------------------------------------------------------------------------------------------------------------------+------+

*/

create table nom_percepcion_tipo
(
	id bigint not null
		primary key,
	descripcion varchar,
	codigo varchar
);