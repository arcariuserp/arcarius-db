/*
    tabla para dar permisos a los empleados para ver los tablero o dashboard
*/

create table rpt_tablero_empleado(
	id bigserial primary key,
	id_rpt_tablero bigint not null references rpt_tablero,
	id_rh_empleado bigint not null references rh_empleado
);
