/*
tabla para almacenar los archivos de empleados con respecto al checklist
*/


create table rh_checklist_archivo
(
	id bigserial
		primary key,
	id_rh_empleado bigint not null
		constraint fk_rh_checklist_archivo_empleado
			references rh_empleado (id),
	id_rh_checklist_componente bigint not null
		constraint fk_rh_checklist_archivo_componente
			references rh_checklist_componente (id),
	nombre varchar,
	imagen bytea,
	fecha date default CURRENT_DATE,
	tumbnail bytea,
	fecha_registro timestamp default CURRENT_TIMESTAMP
);
