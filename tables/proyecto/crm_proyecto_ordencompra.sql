/*
    tabla para ingresar ordenes de compra de los clientes de los proyectos
*/

create table crm_proyecto_ordencompra
(
	id bigserial
		primary key,
	id_crm_proyecto bigint not null
		constraint fk_id_crm_proyecto
			references crm_proyecto,
	importe numeric not null,
	fecha date not null,
	folio varchar,
	observacion varchar,
	id_fin_moneda bigint
		references fin_moneda
);