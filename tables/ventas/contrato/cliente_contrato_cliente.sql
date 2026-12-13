/*
    tabla para crear los contratos de los clientes con fecha de vigencia
    la columna archivo es para guardar el contrato pdf firmado
*/

create table cliente_contrato_cliente(
	id bigserial primary key,
	id_cliente_contrato bigint not null references cliente_contrato,
	id_cliente bigint not null references cliente,
	fecha date not null,
	fecha_inicia date not null,
	fecha_termina date,
	contrato text,      -- texto del contrato en html, quedaria obsoleto para usar archivos word docx
	archivo bytea       -- archivo es para guardar el contrato pdf firmado
);