/*
tabla para almacenar los horarios de los empleados, se almacena la hora de inicio y fin de la jornada laboral 
y de la comida por cada día de la semana.
Cuando tenemos columnas con null, quiere decir que no esta definido dicho horario con respecto a comida y jornada laboral, 
si es null, quiere decir que no hay horario definido para ese día y corresponde a un día libre, 
por ejemplo si el empleado no trabaja los domingos, entonces las columnas de domingo serán null.
*/


create table rh_empleado_horario(
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado,
	jornada_lunes_inicia time,
	jornada_lunes_termina time,
	jornada_martes_inicia time,
	jornada_martes_termina time,
	jornada_miercoles_inicia time,
	jornada_miercoles_termina time,
	jornada_jueves_inicia time,
	jornada_jueves_termina time,
	jornada_viernes_inicia time,
	jornada_viernes_termina time,
	jornada_sabado_inicia time,
	jornada_sabado_termina time,
	jornada_domingo_inicia time,
	jornada_domingo_termina time,
	comida_lunes_inicia time,
	comida_lunes_termina time,
	comida_martes_inicia time,
	comida_martes_termina time,
	comida_miercoles_inicia time,
	comida_miercoles_termina time,
	comida_jueves_inicia time,
	comida_jueves_termina time,
	comida_viernes_inicia time,
	comida_viernes_termina time,
	comida_sabado_inicia time,
	comida_sabado_termina time,
	comida_domingo_inicia time,
	comida_domingo_termina time,
	id bigserial
		primary key,
	constraint uq_empleado
		unique (id, id_rh_empleado)
);