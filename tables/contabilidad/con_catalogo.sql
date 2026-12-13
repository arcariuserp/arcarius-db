/*
    catalogo contable
	id_catalogo_tipo:
		1 activo deudor
		2 activo acreedor
		3 pasivo deudor
		4 pasivo acreedor
		5 capital deudor
		6 capital acreedor
		7 resultados deudor
		8 resultados acreedor
		9 orden deudor
		10 orden acreedor

	clasificacio:
		1 titulo
		2 subtitulo
		3 mayor
		4 auxiliar

+-----------+----------------+-------------+--------+--------------+--+----------+----------------+------------------------------+-------------------+-------------+---------------------+-----+--------------------------+----------------------+---------------+------+-------+----------------------------+----------------------+-------------------+-------------------+---------------+------------------+---------+------------+--------------------------+-----------------------+
|descripcion|id_catalogo_tipo|clasificacion|id_padre|cuenta        |id|financiera|id_clasificacion|id_con_catalogo_complementaria|id_con_catalogo_sat|id_fin_moneda|id_con_catalogo_extra|final|id_con_catalogo_tipo_gasto|id_con_catalogo_agrupa|id_conf_empresa|activa|entrada|id_con_catalogo_creditodeuda|id_con_catalogo_fiscal|id_con_catalogo_nif|descripcion_alterna|id_fis_catalogo|id_fis_informativo|colectiva|presupuestal|fecha_registro            |id_rh_empleado_registro|
+-----------+----------------+-------------+--------+--------------+--+----------+----------------+------------------------------+-------------------+-------------+---------------------+-----+--------------------------+----------------------+---------------+------+-------+----------------------------+----------------------+-------------------+-------------------+---------------+------------------+---------+------------+--------------------------+-----------------------+
|Activo     |1               |1            |0       |1000-0000-0000|1 |false     |0               |null                          |1                  |101          |null                 |false|null                      |null                  |null           |true  |true   |null                        |null                  |null               |null               |null           |null              |false    |false       |2024-05-08 20:12:36.333561|null                   |
+-----------+----------------+-------------+--------+--------------+--+----------+----------------+------------------------------+-------------------+-------------+---------------------+-----+--------------------------+----------------------+---------------+------+-------+----------------------------+----------------------+-------------------+-------------------+---------------+------------------+---------+------------+--------------------------+-----------------------+

*/

create table con_catalogo(
	id integer not null primary key,
    descripcion varchar not null,
	id_catalogo_tipo integer not null,
	clasificacion integer not null,
	id_padre integer not null,
	cuenta varchar(50) not null constraint pk_cuenta_catalogo unique,
	financiera boolean,
	id_clasificacion bigint,
	id_con_catalogo_complementaria bigint
		constraint fk_id_con_catalogo_complementaria
			references con_catalogo
		constraint fk_id_con_catalogo_complementaria
			references con_catalogo,
	id_con_catalogo_sat bigint
		constraint fk_id_con_catalogo_sat
			references con_catalogo_sat match full,
	id_fin_moneda bigint default 1
		constraint fk_id_fin_moneda
			references fin_moneda match full,
	id_con_catalogo_extra bigint
		constraint fk_id_con_catalogo_extra
			references con_catalogo
		constraint fk_id_con_catalogo_extra
			references con_catalogo,
	final boolean default true,
	id_con_catalogo_tipo_gasto bigint
		constraint fk_id_con_catalogo_tipo_gasto
			references con_catalogo_tipo_gasto match full,
	id_con_catalogo_agrupa bigint
		constraint fk_id_con_catalogo_agrupa
			references con_catalogo_agrupa match full,
	id_conf_empresa bigint
		constraint fk_id_conf_empresa
			references conf_empresa (id) match full,
	activa boolean default true,
	entrada boolean default true,
	id_con_catalogo_creditodeuda bigint
		constraint fk_id_con_catalogo_creditodeuda
			references con_catalogo_creditodeuda,
	id_con_catalogo_fiscal bigint
		constraint fk_id_con_catalogo_fiscal
			references con_catalogo_fiscal,
	id_con_catalogo_nif bigint
		constraint fk_id_con_catalogo_nif
			references con_catalogo_nif,
	descripcion_alterna varchar,
	id_fis_catalogo bigint
		constraint fk_id_fis_catalogo
			references fis_catalogo,
	id_fis_informativo bigint
		constraint fk_id_fis_informativo
			references fis_informativo,
	colectiva boolean default false,
	presupuestal boolean default false,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado,
	constraint pk_id_con_catalogo
		primary key ()
);