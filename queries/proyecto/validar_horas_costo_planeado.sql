/*
    Objetivo:
      Comparar los KPI calculados desde nom_registro_proyecto con la salida de
      prop_crm_proyecto para un proyecto y empleado autorizados.

    Parametros DataGrip:
      :numero_empleado  bigint
      :id_proyecto      bigint

    Salida esperada:
      total_horas y costo_numero deben coincidir entre ambos bloques.
*/

select
    tarea.id_crm_proyecto,
    coalesce(sum(registro.horas), 0) total_horas,
    coalesce(sum(registro.horas * coalesce(puesto.costo, 0)), 0) costo_numero,
    count(distinct registro.id_rh_empleado) cantidad
from crm_proyecto_tarea tarea
    inner join nom_registro_proyecto registro
        on registro.id_crm_proyecto_tarea = tarea.id
    inner join rh_empleado empleado
        on empleado.id = registro.id_rh_empleado
    inner join rh_puesto puesto
        on puesto.id = empleado.id_rh_puesto
where tarea.id_crm_proyecto = cast(:id_proyecto as bigint)
group by tarea.id_crm_proyecto;

select prop_crm_proyecto(
    cast(:numero_empleado as bigint),
    cast(:id_proyecto as bigint)
) resultado;
