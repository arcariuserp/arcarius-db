/*
    tabla para seguimiento de presupuesto por clasificacdor de compras.
    Este clasificador dentro de la tabla "doc_compra_clasificador" se puede 
    utiizar en los documentos de compras o dentro de los consumos de materiales de un proyecto.

    De esta manera se puede hacer un seguimiento de los consumos de materiales por proyecto y 
    por clasificador de compras, y comparalos con los presupuestos de cada proyecto.
*/

create table crm_proyecto_presupuesto(
	id bigserial
		primary key,
	id_crm_proyecto bigint not null
		references crm_proyecto (id),
	id_doc_compra_clasificador bigint not null
		references doc_compra_clasificador (id),
	importe numeric default 0.0
		constraint crm_proyecto_presupuesto_importe_check
			check (importe >= (0)::numeric),
	fecha_registro timestamp default CURRENT_TIMESTAMP,
	id_rh_empleado bigint
		references rh_empleado (id),
	id_fin_moneda bigint default 101 not null
		references fin_moneda (id)
);