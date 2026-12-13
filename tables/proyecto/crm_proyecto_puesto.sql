/*
    configuracion de puestos por proyecto, así como el costo por hora de mano de obra.
	tambien se coloca la moneda de dicho costo, por default se pone 101 = MXN o peso Mexicano
*/

create table crm_proyecto_puesto
(
	id bigserial
		primary key,
	id_crm_proyecto bigint not null
		constraint fk_id_crm_proyecto
			references crm_proyecto match full,
	id_rh_puesto bigint not null
		constraint fk_id_rh_puesto
			references rh_puesto (id) match full,
	cantidad numeric default 0,
	costo numeric default 0.0,
	id_fin_moneda bigint default 101 not null
		references fin_moneda
);