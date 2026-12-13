/*
  Detalle auditable del importe real mostrado por el Analizador Presupuestal.
  La fuente coincide con real_mensual de fn_presupuesto_analizador:
  con_poliza_detalle.cargo - con_poliza_detalle.abono.
*/
create or replace function contabilidad.fn_presupuesto_analizador_movimientos(
    p_id_con_periodo bigint,
    p_id_con_catalogo bigint,
    p_id_cc_catalogo bigint,
    p_mes integer
) returns jsonb
language sql
stable
as $$
with ejercicio as (
    select ejercicio::integer ejercicio
    from con_periodo
    where id = p_id_con_periodo
),
periodo_consulta as (
    select id
    from periodo
    where case
        when upper(descripcion) like 'ENE%' then 1 when upper(descripcion) like 'FEB%' then 2
        when upper(descripcion) like 'MAR%' then 3 when upper(descripcion) like 'ABR%' then 4
        when upper(descripcion) like 'MAY%' then 5 when upper(descripcion) like 'JUN%' then 6
        when upper(descripcion) like 'JUL%' then 7 when upper(descripcion) like 'AGO%' then 8
        when upper(descripcion) like 'SEP%' then 9 when upper(descripcion) like 'OCT%' then 10
        when upper(descripcion) like 'NOV%' then 11 when upper(descripcion) like 'DIC%' then 12
    end = greatest(1, least(coalesce(p_mes, 12), 12))
),
movimientos as (
    select d.id,
           e.id id_con_poliza_encabezado,
           e.numero numero_poliza,
           e.fecha,
           tipo.descripcion tipo_poliza,
           e.descripcion poliza_descripcion,
           d.referencia,
           d.descripcion detalle_descripcion,
           coalesce(d.cargo, 0)::numeric cargo,
           coalesce(d.abono, 0)::numeric abono,
           (coalesce(d.cargo, 0) - coalesce(d.abono, 0))::numeric importe_real,
           coalesce(cc_detalle.descripcion, cc_poliza.descripcion) centro_costo
    from con_poliza_detalle d
    inner join con_poliza_encabezado e on e.id = d.id_con_poliza_encabezado
    inner join ejercicio ej on extract(year from e.fecha) = ej.ejercicio
    inner join periodo_consulta mes on mes.id = e.id_periodo
    inner join con_catalogo cuenta on cuenta.id = d.id_con_catalogo
        and coalesce(cuenta.presupuestal, false) = true
    left join con_poliza_tipo tipo on tipo.id = e.id_con_poliza_tipo
    left join cc_catalogo cc_detalle on cc_detalle.id = d.id_cc_catalogo
    left join cc_catalogo cc_poliza on cc_poliza.id = e.id_cc_catalogo
    where d.id_con_catalogo = p_id_con_catalogo
      and coalesce(d.id_cc_catalogo, e.id_cc_catalogo) = p_id_cc_catalogo
)
select coalesce(jsonb_agg(jsonb_build_object(
    'id', id,
    'idConPolizaEncabezado', id_con_poliza_encabezado,
    'numeroPoliza', numero_poliza,
    'fecha', fecha,
    'tipoPoliza', tipo_poliza,
    'polizaDescripcion', poliza_descripcion,
    'referencia', referencia,
    'detalleDescripcion', detalle_descripcion,
    'cargo', cargo,
    'abono', abono,
    'importeReal', importe_real,
    'centroCosto', centro_costo
) order by fecha, numero_poliza, id), '[]'::jsonb)
from movimientos;
$$;
