/*
tabla de referencia para determinar que puesto reporta a que puesto
*/

create table rh_puesto_reporta(
	id bigserial primary key,
	id_rh_puesto bigint not null constraint fk_id_rh_puesto references rh_puesto,
	id_rh_puesto_reportado bigint not null constraint fk_id_rh_puesto_reportado references rh_puesto
);