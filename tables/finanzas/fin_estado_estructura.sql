/*
tabla para tener la estructura que tiene un archivo de texto o csv que se importa para poder registrar los movimientos 
del banco y poder conciliar los movimientos bancarios con los movimientos de la empresa.
+--+-------------------+-----+----------+-----+-----+-------------+----------------+----------------+------------------------+------------------------+----------------+-----------+--------------+--------------+
|id|descripcion        |fecha|referencia|cargo|abono|observaciones|cargo_referencia|abono_referencia|cargo_referencia_columna|abono_referencia_columna|fecha_referencia|delimitador|cargo_positivo|abono_positivo|
+--+-------------------+-----+----------+-----+-----+-------------+----------------+----------------+------------------------+------------------------+----------------+-----------+--------------+--------------+
|1 |BANAMEX            |0    |1         |2    |3    |-1           |                |                |null                    |null                    |dd/MM/yyyy      ||          |true          |true          |
|2 |BANORTE            |1    |3         |8    |7    |11           |                |                |null                    |null                    |dd/MM/yyyy      |t          |true          |true          |
|3 |IXE                |0    |1         |4    |5    |3            |                |                |null                    |null                    |dd/MMM/yyyy     ||          |true          |true          |
|4 |SCOTIABANK         |4    |9         |6    |6    |13           |Cargo           |Abono           |7                       |7                       |yyyy/MM/dd      ||          |true          |true          |
|5 |MULTIVA            |0    |2         |4    |5    |1            |                |                |null                    |null                    |DD/MM/YYYY      ||          |true          |true          |
|6 |BANCOMER           |0    |1         |2    |3    |-1           |                |                |null                    |null                    |dd-MM-yyyy      |t          |true          |true          |
|7 |HSBC               |0    |1         |3    |2    |-1           |                |                |null                    |null                    |yyyy/MM/dd      ||          |true          |true          |
|8 |BANAMEX INVERSIONES|0    |1         |4    |4    |2            |Venta de Fondo  |Compra de Fondo |1                       |1                       |dd/MM/yyyy      ||          |true          |true          |
|9 |BAJIO              |1    |3         |5    |6    |4            |                |                |null                    |null                    |dd-MMM-yyyy     |,          |true          |true          |
+--+-------------------+-----+----------+-----+-----+-------------+----------------+----------------+------------------------+------------------------+----------------+-----------+--------------+--------------+

*/

create table fin_estado_estructura
(
	id bigint not null
		primary key,
	descripcion varchar,
	fecha integer not null,
	referencia integer not null,
	cargo integer not null,
	abono integer not null,
	observaciones integer not null,
	cargo_referencia varchar default ''::character varying,
	abono_referencia varchar default ''::character varying,
	cargo_referencia_columna integer,
	abono_referencia_columna integer,
	fecha_referencia varchar default ''::character varying,
	delimitador char,
	cargo_positivo boolean default true,
	abono_positivo boolean default true
);