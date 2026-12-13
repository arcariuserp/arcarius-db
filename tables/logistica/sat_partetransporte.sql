/*
    catalogo de tipo de transporte

+--+------------------------+------+
|id|descripcion             |codigo|
+--+------------------------+------+
|1 |Camión unitario         |PT01  |
|2 |Camión                  |PT02  |
|3 |Tractocamión            |PT03  |
|4 |Remolque                |PT04  |
|5 |Semirremolque           |PT05  |
|6 |Vehículo ligero de carga|PT06  |
|7 |Grúa                    |PT07  |
|8 |Aeronave                |PT08  |
|9 |Barco o buque           |PT09  |
|10|Carro o vagón           |PT10  |
|11|Contenedor              |PT11  |
|12|Locomotora              |PT12  |
+--+------------------------+------+

*/

create table sat_partetransporte
(
	id bigserial
		primary key,
	descripcion varchar,
	codigo varchar
);