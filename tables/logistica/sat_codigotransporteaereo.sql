/*
    catalogo transporte aereo
    algunos:
    +--+------------------------------+------+------------+----+
|id|descripcion                   |codigo|nacionalidad|oaci|
+--+------------------------------+------+------------+----+
|1 |All Nippon Airways LTD        |CA001 |Asiáticas   |ANA |
|2 |Cathay Pacific Airways Limited|CA002 |Asiáticas   |CPA |
|3 |China Southern Airlines       |CA003 |Asiáticas   |CSN |
|4 |Emirates                      |CA004 |Asiáticas   |UAE |
|5 |Hainan Airlines               |CA005 |Asiáticas   |CHH |
+--+------------------------------+------+------------+----+

*/

create table sat_codigotransporteaereo
(
	id bigserial
		primary key,
	descripcion varchar,
	codigo varchar,
	nacionalidad varchar,
	oaci varchar
);