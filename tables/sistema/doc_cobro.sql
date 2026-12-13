/*
catalogo de tipos de cobro.

+--+-----------------------------------+---------------+------------+-----------------+--------+-----+---------------+------+--------+----------------+------+--------------+--------------------------+-----------------------+
|id|descripcion                        |id_con_catalogo|id_fin_banco|descripcion_sat  |comision|banco|id_inv_producto|adeudo|anticipo|id_doc_cobro_sat|codigo|predeterminado|fecha_registro            |id_rh_empleado_registro|
+--+-----------------------------------+---------------+------------+-----------------+--------+-----+---------------+------+--------+----------------+------+--------------+--------------------------+-----------------------+
|1 |Transferencia electrónica de fondos|1              |1           |DETALLE 1 DEL SAT|0       |1    |10             |false |false   |3               |001   |true          |2024-05-08 20:12:39.037592|null                   |
|2 |Efectivo                           |12             |1           |El SAT           |0       |1    |1672           |false |false   |1               |002   |false         |2024-05-08 20:12:39.037592|null                   |
|3 |Tarjeta de Crédito                 |5              |1           |EL SAT           |0       |1    |14             |false |true    |4               |003   |true          |2024-05-08 20:12:39.037592|null                   |
|4 |Tarjeta Débito                     |5              |1           |null             |0       |1    |13             |false |false   |9               |004   |false         |2024-05-08 20:12:39.037592|null                   |
|5 |Por Definir                        |5              |1           |EL SAT           |0       |1    |10             |false |true    |11              |005   |true          |2024-05-08 20:12:39.037592|null                   |
|8 |Cheque Nominativo                  |12             |2           |null             |0       |1    |12             |false |true    |2               |006   |true          |2024-05-08 20:12:39.037592|null                   |
|15|CONDONACION                        |12             |2           |null             |0       |1    |11             |true  |true    |15              |008   |false         |2024-05-08 20:12:39.037592|null                   |
|17|COMPENSACION                       |12             |2           |null             |0       |1    |10             |true  |false   |16              |009   |true          |2024-05-08 20:12:39.037592|null                   |
|19|Monedero Electronico               |5              |3           |null             |10      |1    |1672           |true  |true    |5               |011   |false         |2024-05-08 20:12:39.037592|null                   |
+--+-----------------------------------+---------------+------------+-----------------+--------+-----+---------------+------+--------+----------------+------+--------------+--------------------------+-----------------------+

*/

create table doc_cobro
(
	id bigint not null
		constraint pk_id_doc_cobro
			primary key,
	descripcion varchar(50) not null
		constraint uq_descripcion_doc_cobro
			unique,
	id_con_catalogo bigint
		constraint fk_id_con_catalogo
			references con_catalogo (id),
	id_fin_banco bigint
		constraint fk_id_fin_banco
			references fin_banco (id),
	descripcion_sat varchar,
	comision numeric default 0.00,
	banco integer default 1,
	id_inv_producto bigint
		constraint fk_producto
			references inv_producto (id),
	adeudo boolean default false,
	anticipo boolean default false,
	id_doc_cobro_sat bigint
		constraint fk_id_doc_cobro_sat
			references doc_cobro_sat (id) match full,
	codigo varchar,
	predeterminado boolean default false,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado (id)
);