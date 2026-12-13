/*
catalogo de tipos de cobro
+--+-----------------------------------+------+------+
|id|descripcion                        |codigo|activo|
+--+-----------------------------------+------+------+
|1 |Efectivo                           |01    |true  |
|2 |Cheque Nominativo                  |02    |true  |
|3 |Transferencia electrónica de fondos|03    |true  |
|4 |Tarjetas de crédito                |04    |true  |
|5 |Monedero electrónico               |05    |true  |
|6 |Dinero electrónico                 |06    |true  |
|7 |Vales de despensa                  |08    |true  |
|9 |Tarjeta Débito                     |28    |true  |
|10|Tarjeta de Servicio                |29    |true  |
|11|Por definir                        |99    |true  |
|12|Dación en pago                     |12    |true  |
|13|Pago por subrogación               |13    |true  |
|14|Pago por consignación              |14    |true  |
|15|Condonación                        |15    |true  |
|16|Compensación                       |17    |true  |
|17|Novación                           |23    |true  |
|18|Confusión                          |24    |true  |
|19|Remisión de deuda                  |25    |true  |
|20|Prescripción o caducidad           |26    |true  |
|21|A satisfacción del acreedor        |27    |true  |
|22|Aplicación de anticipos            |30    |true  |
|23|Intermediario pagos                |31    |true  |
+--+-----------------------------------+------+------+

*/

create table doc_cobro_sat
(
	id bigint not null
		primary key,
	descripcion varchar,
	codigo varchar,
	activo boolean default true
);