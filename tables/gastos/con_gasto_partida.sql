/*
    tabla para almacenar las partidas por descripciones que corresponde a los catalogos del SAT, 
    así podemos identificar que partida corresponde a que clave de producto o servicio, 
    y así poder generar los reportes de gastos por partida, ademas de identificar los conceptos que nos estan facturando.
*/

create table con_gasto_partida
(
	id bigserial
		primary key,
	id_con_gasto_detalle bigint not null
		constraint fk_id_con_gasto_detalle
			references con_gasto_detalle,
	id_con_gasto_claveprodserv bigint
		constraint fk_id_con_gasto_claveprodserv
			references con_gasto_claveprodserv (id),
	cantidad numeric,
	precio numeric,
	descripcion varchar,
	importe numeric default 0.00,
	id_sat_claveprodserv bigint
		constraint fk_id_sat_claveprodserv
			references sat_claveprodserv,
	descuento numeric
);