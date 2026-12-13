/*
tabla registrar los importes de una partida de gasto distribuidos entre registros de log_planifica que corresponde  a orden de translado o transporte (carta porte).
*/

create table con_gasto_detalle_log_planifica
(
	id bigserial
		primary key,
	id_con_gasto_detalle bigint not null
		references con_gasto_detalle,
	id_log_planifica bigint not null
		references log_planifica (id),
	importe numeric(18,6) not null
		constraint ck_gasto_log_planifica_importe
			check ((importe > (0)::numeric) AND (importe <> 'NaN'::numeric)),
	observaciones text,
	fecha_registro timestamp with time zone default CURRENT_TIMESTAMP not null,
	constraint uq_gasto_detalle_log_planifica
		unique (id_con_gasto_detalle, id_log_planifica)
);

comment on table con_gasto_detalle_log_planifica is 'Importes de una partida de gasto distribuidos entre registros de log_planifica (OT).';

comment on column con_gasto_detalle_log_planifica.importe is 'Importe asignado en la moneda de con_gasto_detalle. La suma por partida no puede exceder con_gasto_detalle.importe. No representa cantidades fisicas.';

comment on column con_gasto_detalle_log_planifica.fecha_registro is 'Fecha de creacion de la asignacion; no se modifica al cambiar su importe.';

alter table con_gasto_detalle_log_planifica owner to "SuperUser";

create index ix_gasto_detalle_log_planifica_ot
	on con_gasto_detalle_log_planifica (id_log_planifica);
