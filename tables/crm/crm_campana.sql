/*
    catalogo de campañas para crm
*/

create table crm_campana
(
	id bigserial
		primary key,
	descripcion varchar,
	codigo varchar,
	id_fin_moneda bigint
		constraint fk_id_fin_moneda
			references fin_moneda,
	oferta varchar,
	id_crm_campana_estatus bigint
		constraint fk_id_crm_campana_estatus
			references crm_campana_estatus (id),
	id_crm_campana_tipo bigint
		constraint fk_id_crm_campana_tipo
			references crm_campana_tipo (id),
	fecha_inicial date,
	fecha_final date,
	presupuesto numeric default 0,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	id_doc_estatus bigint default 1
		references doc_estatus
);