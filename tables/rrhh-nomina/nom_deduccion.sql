/*
catalogo de deducciones
*/

create table nom_deduccion
(
	id bigint not null
		primary key,
	descripcion varchar,
	id_nom_impuesto bigint not null
		constraint fk_id_nom_impuesto
			references nom_impuesto (id),
	formula varchar,
	fecha date,
	trabajador numeric,
	patron numeric,
	id_con_catalogo bigint
		constraint fk_id_con_catalogo
			references con_catalogo (id),
	tope numeric default 0 not null,
	id2 bigint,
	id_nom_deduccion_tipo bigint
		constraint fk_id_nom_deduccion_tipo
			references nom_deduccion_tipo (id),
	orden integer,
	acumula text default ''::text,
	id_con_catalogo_provision bigint
		constraint fk_id_con_catalogo_provision
			references con_catalogo (id),
	id_con_catalogo_costo bigint
		constraint fk_id_con_catalogo_costo
			references con_catalogo (id),
	id_con_catalogo_admon bigint
		constraint fk_id_con_catalogo_admon
			references con_catalogo (id),
	id_con_catalogo_venta bigint
		constraint fk_id_con_catalogo_venta
			references con_catalogo (id),
	recalcula boolean default false,
	id_nom_deduccion_clasifica bigint default 1 not null
		constraint fk_id_nom_deduccion_clasifica
			references nom_deduccion_clasifica (id),
	observaciones varchar default ''::character varying,
	subsidio boolean default false,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado (id)
);