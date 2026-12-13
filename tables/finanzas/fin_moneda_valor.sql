/*
tabla para tener registro de los tipos de cambios de las monedas, se utiliza para poder tener 
control de los valores de las monedas y poder generar los movimientos financieros de cobro y pago, 
así como para poder hacer conciliaciones bancarias y poder generar los reportes de bancos y cuentas bancarias.

Los tiopos de cambios son utilizados dentro de las operaciones de compras y ventas.
*/

create table fin_moneda_valor
(
	id bigserial
		constraint pk_id_fin_moneda_valor
			primary key,
	id_fin_moneda bigint not null
		constraint fk_id_fin_moneda
			references fin_moneda,
	fecha date not null,
	valor numeric(10,4) not null,
	ajuste numeric default 0.00,
	tc_solventar numeric default 0.0,
	fecha_registro timestamp default now(),
	unique (id_fin_moneda, fecha)
);