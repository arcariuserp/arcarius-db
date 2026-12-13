/*
catalogo de clasificaciones de membresias.

+--+------------+----+-----------------+------------+-------------+-------------+--------------+----------------+-----------------+-------------+--------------+--------------+---------------+-------------+--------------+--------------+---------------+------+-------------------+
|id|descripcion |dias|id_rpt_encabezado|lunes_inicia|lunes_termina|martes_inicia|martes_termina|miercoles_inicia|miercoles_termina|jueves_inicia|jueves_termina|viernes_inicia|viernes_termina|sabado_inicia|sabado_termina|domingo_inicia|domingo_termina|activa|id_clb_periodicidad|
+--+------------+----+-----------------+------------+-------------+-------------+--------------+----------------+-----------------+-------------+--------------+--------------+---------------+-------------+--------------+--------------+---------------+------+-------------------+
|1 |Industrial X|0   |null             |00:00:00    |23:59:00     |00:00:00     |23:59:00      |00:00:00        |23:59:00         |00:00:00     |23:59:00      |00:00:00      |23:59:00       |00:00:00     |23:59:00      |00:00:00      |23:59:00       |true  |4                  |
|2 |Residencial |0   |358              |00:00:00    |00:00:00     |00:00:00     |00:00:00      |00:00:00        |00:00:00         |00:00:00     |00:00:00      |00:00:00      |00:00:00       |00:00:00     |00:00:00      |00:00:00      |00:00:00       |true  |4                  |
|18|Demo isaac  |3   |119              |00:00:00    |00:00:00     |00:00:00     |00:00:00      |00:00:00        |00:00:00         |00:00:00     |00:00:00      |00:00:00      |00:00:00       |00:00:00     |00:00:00      |00:00:00      |00:00:00       |true  |4                  |
+--+------------+----+-----------------+------------+-------------+-------------+--------------+----------------+-----------------+-------------+--------------+--------------+---------------+-------------+--------------+--------------+---------------+------+-------------------+

*/

create table clb_membresia_clasifica
(
	id bigint default nextval('clb_socio_clasifica_id_seq'::regclass) not null
		constraint clb_socio_clasifica_pkey
			primary key,
	descripcion varchar,
	dias numeric default 0,
	id_rpt_encabezado bigint
		constraint fk_id_rpt_encabezado
			references rpt_encabezado (id) match full,
	lunes_inicia time default '00:00:00'::time without time zone,
	lunes_termina time default '23:59:00'::time without time zone,
	martes_inicia time default '00:00:00'::time without time zone,
	martes_termina time default '23:59:00'::time without time zone,
	miercoles_inicia time default '00:00:00'::time without time zone,
	miercoles_termina time default '23:59:00'::time without time zone,
	jueves_inicia time default '00:00:00'::time without time zone,
	jueves_termina time default '23:59:00'::time without time zone,
	viernes_inicia time default '00:00:00'::time without time zone,
	viernes_termina time default '23:59:00'::time without time zone,
	sabado_inicia time default '00:00:00'::time without time zone,
	sabado_termina time default '23:59:00'::time without time zone,
	domingo_inicia time default '00:00:00'::time without time zone,
	domingo_termina time default '23:59:00'::time without time zone,
	activa boolean default true,
	id_clb_periodicidad bigint default 4
		references clb_periodicidad (id)
);