/*
    catalogo de derecho de paso
algunos:

+--+---------------------------------------------------------------------------------+------+-------+-------------------------+
|id|concesionario                                                                    |codigo|derecho|entre                    |
+--+---------------------------------------------------------------------------------+------+-------+-------------------------+
|1 |Vía ferrea del Noroeste (Actualmente Kansas City Southern de México, S.A de C.V.)|CDP001|D-1    |Torreón (Km. DA-251+000) |
|2 |Vía férrea Pacífico-Norte (actualmente Ferrocarril Mexicano, S.A. de C.V.)       |CDP002|D-1    |Torreón (Km. DA-251+000) |
|3 |Vía ferrea del Noroeste (Actualmente Kansas City Southern de México, S.A de C.V.)|CDP003|DPL-1  |Mariscala (Km. A-263+922)|
+--+---------------------------------------------------------------------------------+------+-------+-------------------------+


*/

create table sat_derechosdepaso
(
	id bigserial
		primary key,
	concesionario varchar,
	codigo varchar,
	derecho varchar,
	entre varchar,
	hasta varchar,
	estatus varchar
);
