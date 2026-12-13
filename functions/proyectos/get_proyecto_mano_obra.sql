/* Detalle de mano de obra aplicada y presupuesto calculado por costo/hora y moneda. */
create or replace function proyectos.get_proyecto_mano_obra(
    p_id_crm_proyecto bigint
) returns json
language sql
stable
as $$
with registros_base as (
    select
        hh.id_registro_proyecto,
        hh.id_rh_puesto,
        hh.puesto,
        hh.id_rh_empleado,
        hh.empleado,
        hh.fecha,
        hh.horas,
        hh.dobles,
        hh.triples,
        coalesce(cpp.costo, 0)::numeric costo_hora,
        coalesce(cpp.id_fin_moneda, 101)::bigint id_fin_moneda,
        coalesce(fm.simbolo, case when coalesce(cpp.id_fin_moneda, 101) = 147 then 'USD' else 'MXN' end) moneda,
        coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, hh.fecha), 0), 1)::numeric tipo_cambio
    from proyectos.get_proyecto_horas_hombre(p_id_crm_proyecto) hh
        left join lateral (
            select cpp1.costo, cpp1.id_fin_moneda
            from crm_proyecto_puesto cpp1
            where cpp1.id_crm_proyecto = p_id_crm_proyecto
              and cpp1.id_rh_puesto = hh.id_rh_puesto
            order by cpp1.id desc
            limit 1
        ) cpp on true
        left join fin_moneda fm on fm.id = cpp.id_fin_moneda
    where hh.es_real
), registros as (
    select
        rb.*,
        round(case when rb.id_fin_moneda = 147 then rb.costo_hora * rb.tipo_cambio else rb.costo_hora end, 2)::numeric costo_hora_mxn,
        round(case when rb.id_fin_moneda = 147 then rb.costo_hora else rb.costo_hora / rb.tipo_cambio end, 2)::numeric costo_hora_usd,
        round(rb.costo_hora * rb.horas, 2)::numeric importe_horas,
        round(rb.costo_hora * rb.dobles, 2)::numeric importe_dobles,
        round(rb.costo_hora * rb.triples, 2)::numeric importe_triples,
        round(rb.costo_hora * rb.horas + rb.costo_hora * rb.dobles * 2 + rb.costo_hora * rb.triples * 3, 2)::numeric importe_real,
        round(case when rb.id_fin_moneda = 147
            then (rb.costo_hora * rb.horas + rb.costo_hora * rb.dobles * 2 + rb.costo_hora * rb.triples * 3) * rb.tipo_cambio
            else rb.costo_hora * rb.horas + rb.costo_hora * rb.dobles * 2 + rb.costo_hora * rb.triples * 3 end, 2)::numeric importe_real_mxn,
        round(case when rb.id_fin_moneda = 147
            then rb.costo_hora * rb.horas + rb.costo_hora * rb.dobles * 2 + rb.costo_hora * rb.triples * 3
            else (rb.costo_hora * rb.horas + rb.costo_hora * rb.dobles * 2 + rb.costo_hora * rb.triples * 3) / rb.tipo_cambio end, 2)::numeric importe_real_usd
    from registros_base rb
), presupuesto_horas as (
    select
        coalesce(sum(hh.horas_planeadas), 0)::numeric horas,
        coalesce(sum(case when coalesce(cpp.id_fin_moneda, 101) = 147
            then cpp.costo * hh.horas_planeadas * coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, hh.fecha), 0), 1)
            else cpp.costo * hh.horas_planeadas end), 0)::numeric presupuesto_mxn,
        coalesce(sum(case when coalesce(cpp.id_fin_moneda, 101) = 147
            then cpp.costo * hh.horas_planeadas
            else cpp.costo * hh.horas_planeadas / coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, hh.fecha), 0), 1) end), 0)::numeric presupuesto_usd
    from crm_proyecto_puesto cpp
        inner join proyectos.get_proyecto_horas_hombre(p_id_crm_proyecto) hh
            on hh.id_rh_puesto = cpp.id_rh_puesto
    where cpp.id_crm_proyecto = p_id_crm_proyecto
      and hh.es_real = false
), resumen_empleados as (
    select
        id_rh_empleado, empleado, puesto,
        sum(horas)::numeric horas,
        sum(dobles)::numeric dobles,
        sum(triples)::numeric triples,
        max(costo_hora)::numeric costo_hora,
        max(moneda) moneda,
        sum(importe_real_mxn)::numeric importe_real_mxn,
        sum(importe_real_usd)::numeric importe_real_usd
    from registros
    group by id_rh_empleado, empleado, puesto
), kpis as (
    select
        count(*)::integer registros,
        count(distinct id_rh_empleado)::integer empleados,
        count(distinct id_rh_puesto)::integer puestos,
        coalesce((select horas from presupuesto_horas), 0)::numeric horas_planeadas,
        coalesce(sum(horas), 0)::numeric horas_normales,
        coalesce(sum(dobles), 0)::numeric horas_dobles,
        coalesce(sum(triples), 0)::numeric horas_triples,
        coalesce(sum(horas + dobles + triples), 0)::numeric horas_totales,
        coalesce((select presupuesto_mxn from presupuesto_horas), 0)::numeric presupuesto_mano_obra_mxn,
        coalesce((select presupuesto_usd from presupuesto_horas), 0)::numeric presupuesto_mano_obra_usd,
        round(coalesce(sum(importe_real_mxn), 0), 2)::numeric costo_total_mano_obra_mxn,
        round(coalesce(sum(importe_real_usd), 0), 2)::numeric costo_total_mano_obra_usd
    from registros
)
select json_build_object(
    'kpis', (select json_build_object(
        'registros', k.registros,
        'empleados', k.empleados,
        'puestos', k.puestos,
        'horasPlaneadas', k.horas_planeadas,
        'horasNormales', k.horas_normales,
        'horasDobles', k.horas_dobles,
        'horasTriples', k.horas_triples,
        'horasTotales', k.horas_totales,
        'presupuestoManoObra', k.presupuesto_mano_obra_mxn,
        'presupuestoManoObraMxn', k.presupuesto_mano_obra_mxn,
        'presupuestoManoObraUsd', k.presupuesto_mano_obra_usd,
        'costoTotalManoObra', k.costo_total_mano_obra_mxn,
        'costoTotalManoObraMxn', k.costo_total_mano_obra_mxn,
        'costoTotalManoObraUsd', k.costo_total_mano_obra_usd,
        'importeReal', k.costo_total_mano_obra_mxn,
        'diferenciaPresupuestoRealMxn', k.presupuesto_mano_obra_mxn - k.costo_total_mano_obra_mxn,
        'diferenciaPresupuestoRealUsd', k.presupuesto_mano_obra_usd - k.costo_total_mano_obra_usd
    ) from kpis k),
    'registros', coalesce((select json_agg(row_to_json(r) order by r.puesto, r.empleado, r.fecha) from registros r), '[]'::json),
    'resumenEmpleados', coalesce((select json_agg(row_to_json(e) order by e.puesto, e.empleado) from resumen_empleados e), '[]'::json)
);
$$;
