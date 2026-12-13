/*
    tabla para gestionar la distribución de los gastos a los proyectos y tareas de los proyectos
    por ejemplo, un gasto de 1000 pesos puede distribuirse a dos proyectos diferentes, o a un proyecto y una tarea de ese proyecto.
*/


create table con_gasto_detalle_proyecto
(
	id bigserial
		primary key,
	id_con_gasto_detalle bigint not null
		constraint fk_id_con_gasto_detalle
			references con_gasto_detalle,
	id_crm_proyecto bigint not null
		constraint fk_id_crm_proyecto
			references crm_proyecto,
	importe numeric,
	observaciones varchar,
	id_crm_proyecto_tarea bigint
		references crm_proyecto_tarea
);