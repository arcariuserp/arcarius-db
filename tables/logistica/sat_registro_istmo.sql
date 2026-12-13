/*
    catalogo del corredor interoceanico

+--+------+--------------------+----------+-----+
|id|codigo|descripcion         |inicial   |final|
+--+------+--------------------+----------+-----+
|1 |01    |Coatzacoalcos I     |2024-07-17|null |
|2 |02    |Coatzacoalcos II    |2024-07-17|null |
|3 |03    |Texistepec          |2024-07-17|null |
|4 |04    |San Juan Evangelista|2024-07-17|null |
|5 |05    |Salina Cruz         |2024-07-17|null |
|6 |06    |San Blas Atempa     |2024-07-17|null |
+--+------+--------------------+----------+-----+

*/

create table sat_registro_istmo
(
	id bigserial
		primary key,
	codigo varchar,
	descripcion varchar,
	inicial date,
	final date
);
