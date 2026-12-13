/*
Tabla pare el registro de asistencia de los empleados, 
con esta información el modulo de nomina puede calcular las horas trabajadas, 
los dias trabajados, los dias de vacaciones, etc.

las columnas entra y sale son los tiempos reales de entrada y salida del empleado
se utiliza timezone para mantener la hora local del empleado
la columna de zona_horaria es el timezone del empleado
*/


create table nom_registro
(
	id_rh_empleado bigint not null,
	entra timestamp with time zone,
	sale timestamp with time zone,
	fecha date,
	entrada boolean default false,
	extra_doble numeric default 0 not null,
	horas numeric default 0 not null,
	retardo integer default 0 not null,
	falta integer default 0 not null,
	id bigserial
		constraint pk_id_nom_registro
			primary key,
	id_nom_registro_estatus bigint default 1
		constraint fk_id_nom_registro_estatus
			references nom_registro_estatus (id),
	id_doc_venta_encabezado bigint
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado match full,
	id_nom_registro_ubicacion bigint default 1
		constraint fk_id_nom_registro_ubicacion
			references nom_registro_ubicacion (id) match full,
	extra_triple numeric default 0.0,
	observaciones text,
	id_doc_estatus bigint default 1
		constraint fk_id_doc_estatus
			references doc_estatus match full,
	id_nom_turno bigint not null
		constraint fk_id_nom_turno
			references nom_turno (id) match full,
	id_crm_proyecto bigint
		constraint fk_id_crm_proyecto
			references crm_proyecto match full,
	id_crm_proyecto_extra bigint
		constraint fk_id_crm_proyecto_extra
			references crm_proyecto match full,
	facturable numeric default 0.00,
	id_nom_vacaciones bigint
		constraint fk_id_nom_vacaciones
			references nom_vacaciones (id),
	folio varchar,
	porcent_imss numeric,
	id_nom_nomina bigint
		constraint fk_id_nom_nomina
			references nom_nomina (id),
	te_adicional numeric default 0.00,
	te_regular numeric default 0.00,
	latitud numeric,
	longitud numeric,
	horario_entrada time,
	horario_salida time,
	horario_retardo time,
	id_nom_vacaciones_registro bigint
		references nom_vacaciones_registro (id)
		constraint nom_registro_id_nom_vacaciones_registro_fkey1
			references nom_vacaciones_registro (id),
	adelantada boolean default false not null,
	zona_horaria varchar default 'America/Mexico_City'::character varying,
	sale_comida timestamptz,
	regresa_comida timestamptz
);