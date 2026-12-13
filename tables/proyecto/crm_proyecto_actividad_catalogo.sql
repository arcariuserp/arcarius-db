/*
    Catalogo de actividades de un proyecto
*/

create table crm_proyecto_actividad_catalogo
(
	id bigserial
		primary key,
	id_crm_proyecto_actividad bigint not null
		constraint fk_id_crm_proyecto_actividad
			references crm_proyecto_actividad match full,
	id_crm_catalogo bigint not null
		constraint fk_id_crm_catalogo
			references crm_catalogo (id) match full,
	fecha date default ('now'::text)::date,
	valor numeric default 0.00,
	cadena varchar,
	observaciones text,
	valor_real numeric default 0.0,
	id_crm_indice_productividad bigint not null
		constraint fk_id_crm_indice_productividad
			references crm_indice_productividad (id) match full,
	costo numeric default 0.00
);