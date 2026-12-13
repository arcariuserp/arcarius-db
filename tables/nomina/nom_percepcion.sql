/*
catalogo de percepciones de nomina.
Existe relacion con contabilidad para poder generar las polizas contables de las nominas
*/

create table nom_percepcion
(
	id bigint not null
		primary key,
	descripcion varchar,
	formula varchar,
	integra boolean default false,
	id_con_catalogo bigint
		constraint fk_id_con_catalogo
			references con_catalogo,
	acumula boolean default true not null,
	exento varchar,
	id_nom_percepcion_tipo bigint
		constraint fk_id_nom_percepcion_tipo
			references nom_percepcion_tipo (id) match full,
	orden integer,
	produccion text,
	id_sat_tipohoras bigint default 3
		constraint fk_id_sat_tipohoras
			references sat_tipohoras (id) match full,
	id_sat_tipootropago bigint
		constraint fk_id_sat_tipootropago
			references sat_tipootropago (id) match full,
	variable boolean,
	id_con_catalogo_costo bigint
		constraint fk_id_con_catalogo_costo
			references con_catalogo,
	id_con_catalogo_admon bigint
		constraint fk_id_con_catalogo_admon
			references con_catalogo,
	id_con_catalogo_venta bigint
		constraint fk_id_con_catalogo_venta
			references con_catalogo,
	recalcula boolean default false,
	observaciones varchar default ''::character varying,
	ingresoproyectado boolean default false,
	integra_sbc boolean default true,
	integra_sdi boolean default false,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado
);