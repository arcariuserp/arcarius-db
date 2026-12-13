/*
Respuestas al detalle de los formularios con respecto al catalogo de opciones (respuestas del catalogo)
*/

create table frm_detalle_opciones(
	id bigserial primary key,
	id_frm_detalle bigint not null
		constraint fk_id_frm_detalle
			references frm_detalle,
	id_frm_opciones bigint not null
		constraint fk_id_frm_opciones
			references frm_opciones (id)
);