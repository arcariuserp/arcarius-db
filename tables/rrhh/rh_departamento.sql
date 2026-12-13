/*
catalogo de departamentos de rh
*/

create table rh_departamento
(
	id bigint default nextval('rh_departamento_id_seq'::regclass) not null
		constraint pk_id_rh_departamento
			primary key,
	descripcion varchar(30) not null,
	id_rh_departamento bigint
		constraint fk_id_rh_empleado
			references rh_departamento,
	soporte boolean default false,
	tolerancia_asistencia integer default 0,
	tolerancia_entrada integer default 0,
	tolerancia_permiso integer default 0,
	tolerancia_retardo boolean default false,
	falta_retardo integer default 0,
	tolerancia_falta boolean default false,
	confianza boolean default false not null,
	id_nom_nomina_tipo bigint
		constraint fk_id_nom_nomina_tipo
			references nom_nomina_tipo (id),
	jornada_lunes_inicia time,
	jornada_lunes_termina time,
	jornada_martes_inicia time,
	jornada_martes_termina time,
	jornada_miercoles_inicia time,
	jornada_miercoles_termina time,
	jornada_jueves_inicia time,
	jornada_jueves_termina time,
	jornada_viernes_inicia time,
	jornada_viernes_termina time,
	jornada_sabado_inicia time,
	jornada_sabado_termina time,
	jornada_domingo_inicia time,
	jornada_domingo_termina time,
	id_con_accion bigint
		constraint fk_id_con_accion
			references con_accion (id) match full,
	id_rpt_encabezado bigint
		constraint fk_id_rpt_encabezado
			references rpt_encabezado match full,
	codigo varchar default ''::character varying,
	id_cc_catalogo bigint
		constraint fk_id_cc_catalogo
			references cc_catalogo,
	id_rh_departamento_gasto bigint
		constraint fk_id_rh_departamento_gasto
			references rh_departamento_gasto (id),
	colors varchar,
	id_fin_agrupador bigint
		references fin_agrupador,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado
);