/*
Tabla de referencia para determinar que puesto supervisa a que puesto
*/

create table rh_puesto_supervisa(
	id bigserial primary key,
	id_rh_puesto bigint not null constraint fk_id_rh_puesto references rh_puesto,
	id_rh_puesto_supervisado bigint not null constraint fk_id_rh_puesto_supervisado references rh_puesto
);