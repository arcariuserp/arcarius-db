/*
tabla para registro de presupuesto financiero, el cual se basa en captura por periodos mensuales por centro de costo, departamento y proyecto, 
con la finalidad de poder realizar comparativos entre el presupuesto y los gastos reales.
Los gastos reales se obtienen de la aplicación de póliza contables cuando se generan desde sus respetivomos modulos, como lo son: compras, ventas, inventarios.

*/

create table con_presupuesto(
	id bigserial primary key,
	id_con_periodo bigint not null
		constraint fk_id_con_periodo
			references con_periodo (id),
	id_periodo bigint not null
		constraint fk_id_periodo
			references periodo (id),
	id_cc_catalogo bigint not null
		constraint fk_id_cc_catalogo
			references cc_catalogo,
	id_rh_departamento bigint not null
		constraint fk_id_rh_departamento
			references rh_departamento,
	importe_ml numeric default 0.00,
	id_inv_catalogo bigint
		constraint fk_id_inv_catalogo
			references inv_catalogo,
	id_con_presupuesto_clasifica bigint
		constraint fk_id_con_presupuesto_clasifica
			references con_presupuesto_clasifica (id) match full,
	id_con_catalogo bigint
		constraint fk_id_con_catalogo
			references con_catalogo,
	importe_me numeric,
	id_crm_proyecto bigint
		constraint fk_id_crm_proyecto
			references crm_proyecto,
	id_inv_producto bigint
		constraint fk_id_inv_producto
			references inv_producto,
	id_fin_moneda bigint
		constraint fk_id_fin_moneda
			references fin_moneda
);