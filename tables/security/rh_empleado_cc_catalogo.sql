/*
tabla de referencia paa dar acceso a los empleados a los centros de costo o listas de los centros de costo.
*/

create table rh_empleado_cc_catalogo(
	id bigserial primary key,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado (id) match full,
	id_cc_catalogo bigint
		constraint fk_id_cc_catalogo
			references cc_catalogo (id) match full,
	id_cc_lista bigint
		constraint fk_id_cc_lista
			references cc_lista (id)
);