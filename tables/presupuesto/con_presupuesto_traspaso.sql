/*
tabla para registro de traspasos de presupuesto financiero o adecuacion presupuestal
*/

create table con_presupuesto_traspaso
(
	id bigserial
		primary key,
	fecha date,
	observaciones text,
	id_doc_estatus bigint default 1
		references doc_estatus (id),
	id_doc_tipo bigint default 1127
		references doc_tipo (id),
	folio bigint,
	id_fin_moneda bigint default 101
		references fin_moneda (id)
);
