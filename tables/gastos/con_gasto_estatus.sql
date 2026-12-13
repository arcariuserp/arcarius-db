/*
    tabla de seguimiento e historial de cambios de estatus de los gastos, 
    los registro de esta tabla se gestionar po medio de un componente de estatus,
    e internamente se utilizan trigger para validaciones y afectaciones a otros procesos
*/

create table con_gasto_estatus
(
	id bigserial
		primary key,
	id_con_gasto_encabezado bigint not null
		constraint fk_id_con_gasto_encabezado
			references con_gasto_encabezado,
	id_doc_estatus bigint default 1 not null
		constraint fk_id_doc_estatus
			references doc_estatus,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado,
	fecha timestamp default now() not null,
	descripcion varchar,
	referencia varchar,
	id_doc_estatus_causa bigint
		constraint fk_id_doc_estatus_causa
			references doc_estatus_causa (id) match full,
	id_con_poliza_encabezado bigint
		constraint fk_id_con_poliza_encabezado
			references con_poliza_encabezado match full
);