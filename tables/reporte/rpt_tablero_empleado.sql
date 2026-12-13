/*
    tabla de referencia para relacionar los reportes con los empleados, de esta manera se puede controlar que reportes puede ejecutar cada empleado.
*/


create table rpt_tablero_empleado(
	id bigserial primary key,
	id_rpt_tablero bigint not null references rpt_tablero,
	id_rh_empleado bigint not null references rh_empleado
);
