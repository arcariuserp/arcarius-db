/*
    tabla de relacion entre detalle de venta y tabla inv_stock_auxiliar para obtener numeros de contro como series, lotes, caducidad, fabricacion
*/


create table doc_venta_detalle_propiedad(
	id bigserial primary key,
	id_doc_venta_detalle bigint not null
		constraint fk_id_doc_venta_detalle
			references doc_venta_detalle (id),
	cantidad numeric not null,
	entrega timestamp default now(),
	devolucion timestamp,
	id_inv_stock_auxiliar bigint
		constraint fk_id_inv_stock_auxiliar
			references inv_stock_auxiliar,
	verifica boolean default false
);