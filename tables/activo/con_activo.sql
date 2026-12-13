/*
    tabla donde se almacnan los activos de la empresa, como vehiculos, maquinaria, equipo de computo, etc.
    tambien estara almacenando los extintores ya que estos son propiedad de la empresa y deben capitalizarse dentro de activos
*/
create table con_activo
(
	id bigint default nextval('con_activo_id_seq'::regclass) not null
		primary key,
	descripcion varchar not null,
	fecha date not null,
	monto numeric(15,5) not null,
	dep_fiscal numeric(15,5) not null,
	dep_contable numeric(15,5) not null,
	id_con_activo_estatus bigint not null
		constraint fk_id_con_activo_estatus
			references con_activo_estatus (id),
	depreciacion_acumulada_fiscal numeric not null,
	depreciacion_acumulada_contable numeric not null,
	id_con_catalogo_depreciacion bigint not null
		constraint fk_id_con_catalogo_depreciacion
			references con_catalogo,
	id_con_catalogo_gasto bigint not null
		constraint fk_con_catalogo_depreciacion
			references con_catalogo,
	imagen bytea,
	observaciones varchar,
	id_con_catalogo_activo bigint
		constraint fk_id_con_catalogo_activo
			references con_catalogo,
	unidades numeric default 1
		constraint chk_unidades
			check (unidades > (0)::numeric),
	codigo varchar,
	nombre varchar,
	id_con_activo_clasificacion bigint
		constraint fk_id_con_activo_clasificacion
			references con_activo_clasificacion (id),
	id_con_activo_adquisicion bigint
		constraint fk_id_con_activo_adquisicion
			references con_activo_adquisicion (id),
	localizacion varchar default ''::character varying,
	condicion varchar default ''::character varying,
	id_con_activo_clasificacion2 bigint
		constraint fk_id_con_activo_clasificacion2
			references con_activo_clasificacion2 (id),
	informacion1 varchar,
	informacion2 varchar,
	informacion3 varchar,
	modelo varchar default ''::character varying,
	residuo numeric default 0.00,
	id_con_catalogo_utilidad bigint
		constraint fk_id_con_catalogo_utilidad
			references con_catalogo,
	id_con_catalogo_perdida bigint
		constraint fk_id_con_catalogo_perdida
			references con_catalogo,
	serie varchar,
	vidautil numeric default 0,
	id_con_activo_depreciacion_tipo bigint
		constraint fk_id_con_activo_depreciacion_tipo
			references con_activo_depreciacion_tipo (id) match full,
	logistica boolean default false,
	log_mantenimiento numeric default 0.00,
	log_depreciacion numeric default 0.00,
	id_doc_compra_detalle bigint
		constraint fk_id_doc_compra_detalle
			references doc_compra_detalle,
	tarjetacombustible varchar,
	id_sat_tipocarro bigint
		references sat_tipocarro (id),
	id_sat_configautotransporte bigint
		references sat_configautotransporte (id),
	matricula varchar,
	id_sat_tipopermiso bigint
		references sat_tipopermiso (id),
	id_sat_tiporemolque bigint
		references sat_tiporemolque (id),
	anio varchar default ''::character varying,
	id_con_activo_fabricante bigint
		references con_activo_fabricante (id),
	permiso_sct varchar,
	flotilla boolean default false,
	pesobruto numeric default 0,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado,
	id_sat_claveprodservcp bigint
		references sat_claveprodservcp (id),
	id_sat_materialpeligroso bigint
		references sat_materialpeligroso (id),
	id_sat_tipoembalaje bigint
		references sat_tipoembalaje (id)
);