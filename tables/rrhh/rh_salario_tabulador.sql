/*
* Tabla para almacenar los salarios de los puestos con respecto al tipo de proyecto
*/
create table rh_salario_tabulador(
	id bigserial
		primary key,
	id_rh_puesto bigint
		references rh_puesto (id),
	id_crm_proyecto_tipo bigint
		references crm_proyecto_tipo (id),
	sueldo numeric,
	salario numeric,
	sdi numeric
);