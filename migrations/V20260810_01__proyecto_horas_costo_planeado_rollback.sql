/*
    Revierte V20260810_01__proyecto_horas_costo_planeado.sql.
    Restaura el contrato y comportamiento previo de prop_crm_proyecto.
*/

begin;

drop index if exists ix_nom_registro_proyecto_tarea;

create or replace function prop_crm_proyecto(numeroempleado bigint, numero bigint)
returns jsonb
language plpgsql
as $$
declare
    Respuesta jsonb;
    CostoHorasHombre numeric = 0.0;
    CantidadHombre numeric = 0.0;
    TotalHoras numeric = 0.0;
    PermisoModificar boolean = false;
begin
    PermisoModificar := (
        select permitido
        from rh_empleado_privilegio
        where id_rh_empleado = NumeroEmpleado
          and id_rh_privilegio = 39
    );

    select sum(registro.horas * puesto.costo)
    into CostoHorasHombre
    from crm_proyecto_tarea tarea
        inner join nom_registro_proyecto registro
            on registro.id_crm_proyecto_tarea = tarea.id
        inner join rh_empleado empleado
            on empleado.id = registro.id_rh_empleado
        inner join rh_puesto puesto
            on puesto.id = empleado.id_rh_puesto
    where tarea.id_crm_proyecto = Numero;

    select count(distinct registro.id_rh_empleado)
    into CantidadHombre
    from crm_proyecto_tarea tarea
        inner join nom_registro_proyecto registro
            on registro.id_crm_proyecto_tarea = tarea.id
    where tarea.id_crm_proyecto = 64;

    select sum(tarea.horas)
    into TotalHoras
    from crm_proyecto_tarea tarea
        inner join nom_registro_proyecto registro
            on registro.id_crm_proyecto_tarea = tarea.id
    where tarea.id_crm_proyecto = 64;

    select array_to_json(array_agg(row_to_json(datos)))
    into Respuesta
    from (
        select
            proyecto.id,
            proyecto.descripcion,
            count(tarea.id) conteo,
            count(tarea.fecha_inicial_base) base,
            coalesce(min(tarea.fecha_inicial::date), proyecto.fecha_inicial) fecha_inicial,
            coalesce(max(tarea.fecha_final::date), proyecto.fecha_final) fecha_final,
            proyecto.texto,
            to_char(coalesce(CostoHorasHombre, 0), '9,999,999,999D00') costo,
            coalesce(CantidadHombre, 0) cantidad,
            coalesce(TotalHoras, 0) total_horas,
            coalesce(PermisoModificar, true) permiso_modificar
        from crm_proyecto proyecto
            left join crm_proyecto_tarea tarea
                on tarea.id_crm_proyecto = proyecto.id
        where proyecto.id = Numero
        group by proyecto.id
    ) datos;

    return Respuesta;
end;
$$;

comment on function prop_crm_proyecto(bigint, bigint) is
    'Obtiene informacion de propiedades del proyecto.';

commit;
