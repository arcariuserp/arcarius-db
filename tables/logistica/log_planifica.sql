/*
    Tabla de registro de carta porte
*/

create table log_planifica
(
	id bigserial
		primary key,
	id_doc_venta_encabezado bigint
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado,
	id_cliente_domicilio bigint
		constraint fk_id_cliente_domicilio
			references cliente_domicilio (id),
	fecha_inicial date,
	fecha_final date,
	observaciones varchar,
	id_cliente_domicilio_origen bigint
		constraint fk_id_cliente_domicilio_origen
			references cliente_domicilio (id),
	distancia numeric,
	hora numeric,
	hora_extra numeric,
	cantidad_combustible numeric,
	mantenimiento numeric,
	depreciacion numeric,
	caseta numeric,
	viatico numeric,
	seguro numeric,
	otro numeric,
	hora_costo numeric,
	hora_extra_costo numeric,
	costo_combustible numeric,
	id_log_combustible bigint
		constraint log_planifica_log_combustible_id_fk
			references log_combustible (id),
	id_sat_tipodeservicio bigint
		references sat_tipodeservicio (id),
	id_sat_clavetipocarga bigint
		references sat_clavetipocarga (id),
	id_sat_figuratransporte bigint
		references sat_figuratransporte (id),
	id_sat_partetransporte bigint
		references sat_partetransporte (id),
	id_sat_tipoembalaje bigint
		references sat_tipoembalaje (id),
	id_sat_materialpeligroso bigint
		references sat_materialpeligroso (id),
	id_sat_puertoestacion bigint
		references sat_puertoestacion (id),
	id_sat_tipo_puertoestacion bigint
		references sat_tipo_puertoestacion (id),
	id_sat_cvetransporte bigint
		references sat_cvetransporte (id),
	id_sat_tipodetrafico bigint
		references sat_tipodetrafico (id),
	id_sat_contenedor bigint
		references sat_contenedor (id),
	id_sat_derechosdepaso bigint
		references sat_derechosdepaso (id),
	id_sat_codigotransporteaereo bigint
		references sat_codigotransporteaereo (id),
	id_sat_contenedormaritimo bigint
		references sat_contenedormaritimo (id),
	id_log_movimiento bigint
		references log_movimiento (id),
	folio bigint,
	id_doc_estatus bigint
		references doc_estatus,
	fecha timestamp default now() not null,
	id_conf_sucursal_origen bigint
		references conf_sucursal_domicilio (id),
	id_conf_sucursal_destino bigint
		references conf_sucursal_domicilio (id),
	internacional boolean default false,
	entrada_salida_merc varchar(7)
		check (entrada_salida_merc is null or entrada_salida_merc in ('Entrada', 'Salida')),
	id_pais_origen_destino bigint
		references pais (id),
	id_rh_empleado bigint
		references rh_empleado
		constraint log_planifica_id_rh_empleado_fkey1
			references rh_empleado,
	id_con_activo bigint
		references con_activo
		constraint log_planifica_id_con_activo_fkey1
			references con_activo,
	hora_inicial time,
	hora_final time,
	remitente_nombre varchar,
	remitente_rfc varchar
		constraint remitente_rfc_chk
			check ((remitente_rfc)::text ~ '^[A-ZÑ&]{3,4}\d{6}[A-Z0-9]{3}$'::text),
	remitente_codigo varchar,
	remitente_calle varchar,
	remitente_num_ext varchar,
	remitente_num_int varchar,
	remitente_codigopostal varchar not null,
	id_remitente_colonia bigint,
	id_remitente_localidad bigint,
	id_remitente_municipio bigint not null,
	destinatario_nombre varchar,
	destinatario_rfc varchar
		constraint destinatario_rfc_chk
			check ((destinatario_rfc)::text ~ '^[A-ZÑ&]{3,4}\d{6}[A-Z0-9]{3}$'::text),
	destinatario_codigo varchar,
	destinatario_calle varchar,
	destinatario_num_ext varchar,
	destinatario_num_int varchar,
	destinatario_codigopostal varchar not null,
	id_destinatario_colonia bigint,
	id_destinatario_localidad bigint,
	id_destinatario_municipio bigint not null,
	id_con_activo_remolque bigint
		references con_activo,
	idccp varchar default ''::character varying,
	id_sat_registro_istmo_origen bigint
		references sat_registro_istmo (id),
	id_sat_registro_istmo_destino bigint
		references sat_registro_istmo (id)
);
