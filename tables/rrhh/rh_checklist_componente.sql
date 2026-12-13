/*
tabla con las descripcion que identifican a los documentos que formaran parte del expediente electronico del empleados
Se cuenta con columna de periodicidad para poder dar un seguimiento de vigencia o vencimiento a los documentos para poder subir nuevos documentos actualizados.
*/

create table rh_checklist_componente
(
	id bigserial
		primary key,
	id_rh_checklist bigint
		constraint fk_id_rh_checklist
			references rh_checklist match full,
	descripcion varchar,
	cantidad numeric,
	obligatorio boolean default false,
	periodicidad integer default 12
);