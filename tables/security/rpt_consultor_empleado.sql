-- Tabla: rpt_consultor_empleado
-- Módulo: Dashboard dinámico
-- Propósito: Relaciona consultores con empleados.
-- Estado: PROPUESTA.

create table rpt_consultor_empleado
(
	id bigserial
		primary key,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado match full,
	id_rpt_consultor bigint not null
		constraint fk_id_rpt_consultor
			references rpt_consultor match full
);
