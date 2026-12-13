/*
   Seguimiento de expedientes por empleado y componente del checklist.

   Devuelve una fila por empleado y documento requerido. De esta forma el
   resultado puede utilizarse directamente como origen de un reporte y permite
   filtrar por pendiente, vencido, incompleto o cumplido.

   La consulta utiliza la relación directa de rh_checklist_archivo con
   rh_empleado y rh_checklist_componente. No utiliza rh_checklist_empleado.
*/

with documentos as (
    select
        archivo.id,
        archivo.id_rh_empleado,
        archivo.id_rh_checklist_componente,
        archivo.nombre,
        archivo.fecha,
        archivo.fecha_registro,
        componente.periodicidad,
        case
            when coalesce(componente.periodicidad, 0) <= 0 then null::date
            when archivo.fecha is null then null::date
            else (archivo.fecha + make_interval(months => componente.periodicidad))::date
        end as fecha_vencimiento,
        case
            when coalesce(componente.periodicidad, 0) <= 0 then true
            when archivo.fecha is null then false
            else (archivo.fecha + make_interval(months => componente.periodicidad))::date >= current_date
        end as es_vigente
    from rh_checklist_archivo archivo
    inner join rh_checklist_componente componente
        on componente.id = archivo.id_rh_checklist_componente
),
resumen_documentos as (
    select
        id_rh_empleado,
        id_rh_checklist_componente,
        count(*) as documentos_entregados,
        count(*) filter (where es_vigente) as documentos_vigentes,
        count(*) filter (where not es_vigente) as documentos_no_vigentes,
        max(fecha) as fecha_ultima_entrega,
        max(fecha_vencimiento) as fecha_vencimiento,
        string_agg(
            format(
                '%s | entrega: %s | vencimiento: %s | %s',
                coalesce(nombre, 'Sin nombre'),
                coalesce(to_char(fecha, 'DD/MM/YYYY'), 'Sin fecha'),
                coalesce(to_char(fecha_vencimiento, 'DD/MM/YYYY'), 'Sin vencimiento'),
                case when es_vigente then 'Vigente' else 'Vencido o sin fecha' end
            ),
            E'\n' order by fecha desc nulls last, fecha_registro desc nulls last
        ) as detalle_documentos
    from documentos
    group by id_rh_empleado, id_rh_checklist_componente
),
base as (
    select
        empleado.id as id_empleado,
        empleado.numero as numero_empleado,
        concat_ws(
            ' ',
            nullif(trim(empleado.nombre), ''),
            nullif(trim(empleado.paterno), ''),
            nullif(trim(empleado.materno), '')
        ) as empleado,
        empleado.id_rh_estatus,
        puesto.id as id_puesto,
        puesto.descripcion as puesto,
        departamento.id as id_departamento,
        departamento.descripcion as departamento,
        checklist.id as id_checklist,
        checklist.descripcion as checklist,
        componente.id as id_checklist_componente,
        componente.descripcion as documento_requerido,
        greatest(coalesce(componente.cantidad, 1), 1)::integer as cantidad_requerida,
        coalesce(componente.obligatorio, false) as obligatorio,
        coalesce(componente.periodicidad, 0) as periodicidad_meses
    from rh_empleado empleado
    left join rh_puesto puesto
        on puesto.id = empleado.id_rh_puesto
    left join rh_departamento departamento
        on departamento.id = empleado.id_rh_departamento
    cross join rh_checklist_componente componente
    inner join rh_checklist checklist
        on checklist.id = componente.id_rh_checklist
    where empleado.id_rh_estatus = 1
    -- Para incluir empleados de cualquier estatus, quitar la condición anterior.
)
select
    base.id_empleado,
    base.numero_empleado,
    base.empleado,
    base.id_puesto,
    base.puesto,
    base.id_departamento,
    base.departamento,
    base.id_checklist,
    base.checklist,
    base.id_checklist_componente,
    base.documento_requerido,
    base.obligatorio,
    base.cantidad_requerida,
    base.periodicidad_meses,
    coalesce(resumen.documentos_entregados, 0) as documentos_entregados,
    coalesce(resumen.documentos_vigentes, 0) as documentos_vigentes,
    coalesce(resumen.documentos_no_vigentes, 0) as documentos_no_vigentes,
    greatest(
        base.cantidad_requerida - coalesce(resumen.documentos_vigentes, 0),
        0
    ) as documentos_faltantes,
    resumen.fecha_ultima_entrega,
    resumen.fecha_vencimiento,
    resumen.detalle_documentos,
    case
        when not base.obligatorio then 'Opcional'
        when coalesce(resumen.documentos_vigentes, 0) >= base.cantidad_requerida then 'Cumplido'
        when coalesce(resumen.documentos_entregados, 0) > 0
             and coalesce(resumen.documentos_vigentes, 0) = 0 then 'Vencido o sin vigencia'
        when coalesce(resumen.documentos_entregados, 0) > 0 then 'Incompleto'
        else 'Pendiente'
    end as estatus_cumplimiento,
    case
        when not base.obligatorio then true
        else coalesce(resumen.documentos_vigentes, 0) >= base.cantidad_requerida
    end as cumple
from base
left join resumen_documentos resumen
    on resumen.id_rh_empleado = base.id_empleado
   and resumen.id_rh_checklist_componente = base.id_checklist_componente
order by
    base.departamento,
    base.puesto,
    base.empleado,
    base.checklist,
    base.documento_requerido;
