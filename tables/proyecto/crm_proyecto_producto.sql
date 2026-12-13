/*
    configuracion de prouectos por proyecto
*/

create table crm_proyecto_producto
(
	id bigserial
		primary key,
	id_inv_producto bigint
		constraint fk_id_inv_producto
			references inv_producto,
	id_crm_proyecto bigint
		constraint fk_id_crm_proyecto
			references crm_proyecto,
	cantidad numeric default 0,
	observaciones varchar
);