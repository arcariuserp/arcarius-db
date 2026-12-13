/*
Tabla de configuraciones de parametros para las consultas,
cada parametro tiene un tipo que indica como se mostrara la informacion del parametro.

+--+----------------+-----------+---------------------+---------+----------------------------------------------------------------------------------------------------------------------------------------------+----------------------------+------------+---------+----------+
|id|id_rpt_consultor|descripcion|id_rpt_parametro_tipo|variable |consulta                                                                                                                                      |columna                     |tabla       |condicion|componente|
+--+----------------+-----------+---------------------+---------+----------------------------------------------------------------------------------------------------------------------------------------------+----------------------------+------------+---------+----------+
|1 |102             |@Inicio    |3                    |@Inicio  |                                                                                                                                              |null                        |null        |null     |null      |
|2 |102             |@Final     |3                    |@Final   |                                                                                                                                              |null                        |null        |null     |null      |
|3 |122             |@proyecto  |6                    |@proyecto|                                                                                                                                              |codigo || ' ' || descripcion|crm_proyecto|null     |null      |
|4 |126             |@proyecto  |4                    |@proyecto|select -1 as id , 'Todos' as descripcion                                                                                                      |null                        |null        |null     |null      |
|  |                |           |                     |         |union all                                                                                                                                     |                            |            |         |          |
|  |                |           |                     |         |(select id, descripcion from crm_proyecto order by descripcion)                                                                               |                            |            |         |          |
|5 |126             |@estatus   |4                    |@estatus |select -1 as id , 'Todos' as descripcion                                                                                                      |null                        |null        |null     |null      |
|  |                |           |                     |         |union all                                                                                                                                     |                            |            |         |          |
|  |                |           |                     |         |(select id, descripcion from rh_estatus order by descripcion)                                                                                 |                            |            |         |          |
|17|127             |@proyecto  |4                    |@proyecto|select -1 as id, 'todos' as descripcion                                                                                                       |null                        |null        |null     |null      |
|  |                |           |                     |         |union all                                                                                                                                     |                            |            |         |          |
|  |                |           |                     |         |(select id,'['||codigo||'] '|| descripcion as descripcion                                                                                     |                            |            |         |          |
|  |                |           |                     |         |from crm_proyecto                                                                                                                             |                            |            |         |          |
|  |                |           |                     |         |order by                                                                                                                                      |                            |            |         |          |
|  |                |           |                     |         |2)                                                                                                                                            |                            |            |         |          |
|18|127             |@estatus   |4                    |@estatus |select -1 as id, 'todos' as descripcion                                                                                                       |null                        |null        |null     |null      |
|  |                |           |                     |         |union all                                                                                                                                     |                            |            |         |          |
|  |                |           |                     |         |(select id,descripcion                                                                                                                        |                            |            |         |          |
|  |                |           |                     |         |from rh_estatus                                                                                                                               |                            |            |         |          |
|  |                |           |                     |         |order by                                                                                                                                      |                            |            |         |          |
|  |                |           |                     |         |2                                                                                                                                             |                            |            |         |          |
|  |                |           |                     |         |)                                                                                                                                             |                            |            |         |          |
+--+----------------+-----------+---------------------+---------+----------------------------------------------------------------------------------------------------------------------------------------------+----------------------------+------------+---------+----------+

*/

create table rpt_consultor_parametro(
	id bigserial		primary key,
	id_rpt_consultor bigint not null constraint fk_id_rpt_consultor references rpt_consultor match full,
	descripcion varchar,
	id_rpt_parametro_tipo bigint constraint fk_id_rpt_parametro_tipo references rpt_parametro_tipo (id) match full,
	variable varchar,
	consulta varchar,
	columna varchar,
	tabla varchar,
	condicion varchar,
	componente varchar
);