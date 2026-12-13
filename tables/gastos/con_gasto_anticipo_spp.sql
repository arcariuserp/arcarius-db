/*
    tabla de registro de anticipos de gastos, se utiliza para registrar los anticipos 
    de gastos realizados a proveedores a traves del sistema SPP (solicitud pago proveedores)
    La información de los SPP se almacenan dentro de las tablas de compras, y se identifican
	por el id_doc_tipo = 1111	"Solicitud Pago Proveedor"
*/

create table con_gasto_anticipo_spp
(
	id bigserial
		primary key,
	id_con_gasto_encabezado bigint
		references con_gasto_encabezado,
	id_doc_compra_encabezado_spp bigint
		references doc_compra_encabezado,
	importe numeric
		constraint con_gasto_anticipo_spp_importe_check
			check (importe > (0)::numeric),
	fecha_registro timestamp default CURRENT_TIMESTAMP
);