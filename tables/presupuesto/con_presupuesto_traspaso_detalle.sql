/*
tabla con el detalle de los traspasos de presupuesto financiero o adecuacion presupuestal
*/

create table con_presupuesto_traspaso_detalle(
    id bigserial not null primary key,
    id_con_presupuesto_traspaso bigint not null references con_presupuesto_traspaso(id),
    id_con_presupuesto_origen bigint not null references con_presupuesto(id),
	id_con_presupuesto_destino bigint not null references con_presupuesto(id),
	importe_me numeric not null default 0.00,
	importe_ml numeric not null default 0.00,
	observaciones text,
	constraint ck_con_presupuesto_traspaso_detalle_importes check (
		importe_ml >= 0
		and importe_me >= 0
		and (importe_ml > 0 or importe_me > 0)
	)
);
