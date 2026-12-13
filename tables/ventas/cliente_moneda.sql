/*
tabla para relacionar al cliente con la moneda que maneja
solo monedas activas de la tabla fin_moneda.
*/


create table cliente_moneda(
	id bigserial
		primary key,
	id_cliente bigint not null
		constraint fk_id_cliente
			references cliente (id),
	id_fin_moneda bigint not null
		constraint fk_id_fin_moneda
			references fin_moneda (id)
);