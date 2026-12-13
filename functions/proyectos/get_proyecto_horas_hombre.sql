/*
 * Fuente estándar de horas hombre para proyectos.
 *
 * La función mantiene un contrato fijo para que cada cliente pueda sustituir
 * únicamente el origen interno de datos sin modificar la API ni el componente:
 * - horas_planeadas: horas capturadas en la planeación de tareas.
 * - horas, dobles y triples: horas reales aplicadas mediante nómina.
 * - es_real: identifica el tipo de fila.
 */
create or replace function proyectos.get_proyecto_horas_hombre(
    p_id_crm_proyecto bigint
) returns table (
    id_registro_proyecto bigint,
    id_nom_registro bigint,
    id_crm_proyecto bigint,
    id_crm_proyecto_tarea bigint,
    id_rh_empleado bigint,
    id_rh_puesto bigint,
    puesto varchar,
    empleado text,
    fecha date,
    horas_planeadas numeric,
    horas numeric,
    dobles numeric,
    triples numeric,
    es_real boolean
)
language sql
stable
as $$
    select
        nrp.id,
        nrp.id_nom_registro,
        nrp.id_crm_proyecto,
        nrp.id_crm_proyecto_tarea,
        coalesce(nr.id_rh_empleado, nrp.id_rh_empleado),
        rh_puesto.id,
        rh_puesto.descripcion,
        trim(rh_empleado.nombre || ' ' || rh_empleado.paterno || ' ' || coalesce(rh_empleado.materno, '')),
        nr.entra::date,
        0::numeric,
        coalesce(nrp.horas, 0)::numeric,
        coalesce(nrp.dobles, 0)::numeric,
        coalesce(nrp.triples, 0)::numeric,
        true
    from nom_registro_proyecto nrp
        inner join nom_registro nr on nr.id = nrp.id_nom_registro
        inner join rh_empleado on rh_empleado.id = coalesce(nr.id_rh_empleado, nrp.id_rh_empleado)
        inner join rh_puesto on rh_puesto.id = rh_empleado.id_rh_puesto
    where nrp.id_crm_proyecto = p_id_crm_proyecto

    union all

    select
        nrp.id,
        nrp.id_nom_registro,
        nrp.id_crm_proyecto,
        nrp.id_crm_proyecto_tarea,
        nrp.id_rh_empleado,
        rh_puesto.id,
        rh_puesto.descripcion,
        trim(rh_empleado.nombre || ' ' || rh_empleado.paterno || ' ' || coalesce(rh_empleado.materno, '')),
        coalesce(crm_proyecto_tarea.fecha_inicial::date, crm_proyecto.fecha_inicial),
        coalesce(nrp.horas, 0)::numeric,
        0::numeric,
        0::numeric,
        0::numeric,
        false
    from nom_registro_proyecto nrp
        inner join crm_proyecto_tarea on crm_proyecto_tarea.id = nrp.id_crm_proyecto_tarea
        inner join crm_proyecto on crm_proyecto.id = crm_proyecto_tarea.id_crm_proyecto
        inner join rh_empleado on rh_empleado.id = nrp.id_rh_empleado
        inner join rh_puesto on rh_puesto.id = rh_empleado.id_rh_puesto
    where crm_proyecto_tarea.id_crm_proyecto = p_id_crm_proyecto
      and nrp.id_nom_registro is null;
$$;
