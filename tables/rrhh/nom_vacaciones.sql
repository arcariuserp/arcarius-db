/*
tabla para el registro de solicitudes de vacaciones
+---+------------------------------------+--------------+--------------------------+------------+-------------+-------------+--------+-----------------------+-----------+-----+--------------+
|id |observacion                         |id_rh_empleado|fecha                     |fecha_inicia|fecha_termina|fecha_regresa|aplicada|id_rh_empleado_autoriza|id_doc_tipo|folio|id_doc_estatus|
+---+------------------------------------+--------------+--------------------------+------------+-------------+-------------+--------+-----------------------+-----------+-----+--------------+
|489|Vacaciones con registro de Actividad|1             |2021-06-25 07:00:00.000000|2021-06-25  |2021-06-30   |2021-08-02   |false   |1                      |1109       |null |29            |
|478|Vacaciones por primera vez          |114           |2021-06-25 07:00:00.000000|2021-06-21  |2021-06-24   |2021-08-02   |false   |1                      |1109       |null |10            |
|320|es una prueba                       |1             |2021-06-25 07:00:00.000000|2021-06-23  |2021-07-09   |2021-08-02   |false   |1                      |1109       |null |10            |
+---+------------------------------------+--------------+--------------------------+------------+-------------+-------------+--------+-----------------------+-----------+-----+--------------+

*/

create table nom_vacaciones(
	id bigserial primary key,
	observacion varchar,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado (id),
	fecha timestamp default now(),
	fecha_inicia date not null,
	fecha_termina date not null,
	fecha_regresa date not null,
	aplicada boolean default false,
	id_rh_empleado_autoriza bigint
		references rh_empleado (id),
	id_doc_tipo bigint default 1109 not null
		references doc_tipo (id),
	folio bigint,
	id_doc_estatus bigint default 1 not null
		references doc_estatus (id)
);