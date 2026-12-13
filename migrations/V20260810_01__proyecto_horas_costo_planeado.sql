/*
    Corrige los KPI de planeacion del modulo de proyectos.

    Tablas consultadas:
      - crm_proyecto
      - crm_proyecto_tarea
      - nom_registro_proyecto
      - rh_empleado
      - rh_puesto
      - rh_empleado_privilegio

    Compatibilidad: PostgreSQL 13+
    Cambio de contrato: agrega costo_numero sin eliminar el campo costo existente.
*/

begin;

create index if not exists ix_nom_registro_proyecto_tarea
    on nom_registro_proyecto (id_crm_proyecto_tarea);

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

    select coalesce(sum(registro.horas * coalesce(puesto.costo, 0)), 0)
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
    where tarea.id_crm_proyecto = Numero;

    select coalesce(sum(registro.horas), 0)
    into TotalHoras
    from crm_proyecto_tarea tarea
        inner join nom_registro_proyecto registro
            on registro.id_crm_proyecto_tarea = tarea.id
    where tarea.id_crm_proyecto = Numero;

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
            coalesce(CostoHorasHombre, 0) costo_numero,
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
    'Obtiene fechas, permisos, recursos, horas y costo planeado del proyecto solicitado.';

commit;
