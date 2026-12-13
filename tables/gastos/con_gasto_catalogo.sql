/*
    tabla o catalogo de conceptos de gasto, se utiliza para clasificar los gastos de acuerdo a su naturaleza y tipo de gasto
*/

create table con_gasto_catalogo
(
	id bigint default nextval('con_gasto_catalogo_id_seq'::regclass) not null
		constraint pk_id_con_gasto_catalogo
			primary key,
	descripcion varchar,
	id_con_catalogo bigint not null
		constraint fk_id_con_catalogo
			references con_catalogo,
	impuesto_separado boolean default false not null,
	id_con_accion bigint
		constraint fk_id_con_accion
			references con_accion (id),
	id_cc_lista bigint
		constraint fk_id_cc_lista
			references cc_lista,
	id_inv_producto bigint
		constraint fk_id_inv_producto
			references inv_producto,
	mo_porcentaje numeric default 0 not null
		constraint ck_mo
			check ((mo_porcentaje >= (0)::numeric) AND (mo_porcentaje <= (100)::numeric)),
	id_con_gasto_clasifica bigint
		constraint fk_id_con_gasto_clasifica
			references con_gasto_clasifica (id) match full,
	id_con_catalogo_costo bigint
		constraint fk_id_con_catalogo_costo
			references con_catalogo,
	id_fin_agrupador bigint
		constraint fk_id_fin_agrupador
			references fin_agrupador (id),
	activo boolean default true,
	refaccion boolean default false,
	combustible boolean default false,
	tope_deducible numeric default 0.00,
	tope_porcentaje boolean default false,
	id_con_catalogo_no_deducible bigint
		constraint fk_id_con_catalogo_no_deducible
			references con_catalogo,
	id_doc_impuesto bigint
		constraint fk_id_doc_impuesto
			references doc_impuesto (id),
	tope_efectivo numeric default 0,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado
);