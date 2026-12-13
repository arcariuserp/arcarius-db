/*
catalogo de presentaciones de alternos

+----+------------------------+------------------+------------------------------------+------------+--------------------------+
|id  |id_inv_alterno_clasifica|codigo            |descripcion                         |presentacion|fecha_registro            |
+----+------------------------+------------------+------------------------------------+------------+--------------------------+
|2201|1                       |060.040.0493.00.01|AGUJA KLEINSASSER, CURVA, IZQUIERDA.|PZA 1 PZA   |2026-03-26 17:11:22.255307|
|4011|1                       |060.169.0019.11.01|BIBERONES. CAPUCHON PROTECTOR.      |PZA 1 PZA   |2026-03-26 17:11:22.255307|
+----+------------------------+------------------+------------------------------------+------------+--------------------------+

*/


create table inv_alterno(
	id bigserial
		primary key,
	id_inv_alterno_clasifica bigint not null
		references inv_alterno_clasifica,
	codigo varchar,
	descripcion varchar,
	presentacion varchar default ''::character varying,
	fecha_registro timestamp default CURRENT_TIMESTAMP
);
