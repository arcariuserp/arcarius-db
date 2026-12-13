/*
    tabla de configruación para determinar el porcentaje de distribucion de los 
    gastos por cada centro de costos
*/

create table cc_lista_distribucion
(
	id bigserial
		constraint pk_id_cc_lista_distribucion
			primary key,
	id_cc_lista bigint not null
		constraint fk_id_cc_lista
			references cc_lista (id),
	id_cc_catalogo bigint not null
		constraint fk_id_cc_catalogo
			references cc_catalogo,
	porcentaje numeric default 0
);