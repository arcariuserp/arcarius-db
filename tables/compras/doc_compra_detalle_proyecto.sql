/*
tabla de distribución del importe de la tabla ddoc_compra_detalle entre 1 o mas proyectos.
Esto es utilizado cuando llega un servicio y este debe ser prorrateado entre 2 o mas proyectos.
por ejemplo, un servicios de fletes, en ocosiones el proveedor factura en una sola factura todos 
los servicios del mes, los cuales corresponden a varios traslados de diferentes proyectos.
*/


create table doc_compra_detalle_proyecto
(
	id bigserial
		primary key,
	id_doc_compra_detalle bigint not null
		constraint fk_id_doc_compra_detalle
			references doc_compra_detalle,
	id_crm_proyecto bigint not null
		constraint fk_id_crm_proyecto
			references crm_proyecto,
	importe numeric,
	observaciones varchar,
	id_crm_proyecto_tarea bigint
		references crm_proyecto_tarea,
	constraint doc_compra_detalle_proyecto_id_doc_compra_detalle_id_crm_pr_key
		unique (id_doc_compra_detalle, id_crm_proyecto)
);