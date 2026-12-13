/*
    tabal de configuración para poder relacionar las claves de producto y servicio del SAT con los catalogos de gastos,
    esto nos permite poder identificar que clave de producto o servicio corresponde a que catalogo de gasto,
    y así poder generar los reportes de gastos por catalogo, ademas de poder bloquer si estos conceptos no corresponde a las relaciones permitidas.
    mientras no se tenga relacion se podra registrar cualquier tipo de gasto, pero una vez que se tenga la relacion, 
    solo se podra registrar los conceptos que esten relacionados a los catalogos de gastos.
*/

create table con_gasto_claveprodserv
(
	id bigserial
		primary key,
	id_con_gasto_catalogo bigint not null
		constraint fk_id_con_gasto_catalogo
			references con_gasto_catalogo (id),
	id_sat_claveprodserv bigint not null
		constraint fk_id_sat_claveprodserv
			references sat_claveprodserv
);