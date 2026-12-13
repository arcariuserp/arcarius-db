/*
tabla que relaciona los empleados con los proyectos de CRM para poder tener acceso y utilizarlos dentro de los procesos internos.
*/

create table rh_empleado_crm_proyecto(
	id bigserial primary key,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado (id) match full,
	id_crm_proyecto bigint not null
		constraint fk_id_crm_proyecto
			references crm_proyecto (id) match full
);