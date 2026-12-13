/*
tabla de referencia entre empleados y documentos de cobro, para saber a que documentos de cobro tiene acceso cada empleado.
*/

create table rh_empleado_doc_cobro(
	id bigserial		primary key,
	id_rh_empleado bigint constraint fk_id_rh_empleado references rh_empleado (id),
	id_doc_cobro bigint constraint fk_id_doc_cobro references doc_cobro (id)
);