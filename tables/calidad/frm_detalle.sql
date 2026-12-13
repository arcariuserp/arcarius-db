/*
detalle de formularios
*/

create table frm_detalle
(
	id bigserial
		primary key,
	id_frm_encabezado bigint not null
		constraint fk_id_frm_encabezado
			references frm_encabezado (id),
	id_frm_campo_tipo bigint not null
		constraint fk_id_frm_campo_tipo
			references frm_campo_tipo (id),
	descripcion varchar,
	orden numeric,
	tabla varchar,
	columna varchar,
	condicion varchar,
	obligatorio boolean default false,
	observaciones text,
	componente varchar,
	titulo boolean default false,
	renglones integer default 1,
	pordefecto varchar default ''::character varying,
	formula_js varchar default ''::character varying,
	id_frm_detalle_opciones bigint
		references frm_detalle_opciones (id),
	valor_default varchar,
	id_frm_opciones_default integer
		references frm_opciones (id),
	id_frm_detalle_padre integer
		references frm_detalle,
	grupo varchar
);