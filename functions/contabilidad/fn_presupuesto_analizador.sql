/*
  Analizador Presupuestal - Fase 1

  Devuelve un JSON con resumen, partidas paginadas y detalle mensual.
  La consulta toma el consumo de con_poliza_detalle como cargo - abono.

  VALIDAR ANTES DE INSTALAR:
  - Los nombres id_con_periodo, id_con_catalogo, id_cc_catalogo,
    id_periodo, cargo y abono en con_saldo.
  - La naturaleza contable de las cuentas presupuestales.
  - Si una cuenta/centro tiene mas de una clasificacion presupuestal.

  Solo se consideran cuentas con con_catalogo.presupuestal = true.
*/
create or replace function contabilidad.fn_presupuesto_analizador(
    p_id_con_periodo bigint,
    p_id_con_presupuesto_clasifica bigint default null,
    p_id_cc_catalogo bigint default null,
    p_cuenta text default null,
    p_descripcion text default null,
    p_mes_corte integer default 12,
    p_vista text default 'ACUMULADA',
    p_estado text default 'TODOS',
    p_pagina integer default 1,
    p_tamano_pagina integer default 50
) returns jsonb
language sql
stable
as $$
with parametros as (
    select greatest(1, least(coalesce(p_mes_corte, 12), 12)) mes_corte,
           greatest(1, coalesce(p_pagina, 1)) pagina,
           greatest(1, least(coalesce(p_tamano_pagina, 50), 200)) tamano
),
periodos_mes as (
    select id,
           case
             when upper(descripcion) like 'ENE%' then 1 when upper(descripcion) like 'FEB%' then 2
             when upper(descripcion) like 'MAR%' then 3 when upper(descripcion) like 'ABR%' then 4
             when upper(descripcion) like 'MAY%' then 5 when upper(descripcion) like 'JUN%' then 6
             when upper(descripcion) like 'JUL%' then 7 when upper(descripcion) like 'AGO%' then 8
             when upper(descripcion) like 'SEP%' then 9 when upper(descripcion) like 'OCT%' then 10
             when upper(descripcion) like 'NOV%' then 11 when upper(descripcion) like 'DIC%' then 12
           end mes
    from periodo
),
-- La clasificacion es una dimension de presupuesto. Si existe mas de una por
-- cuenta/centro, debe definirse una politica antes de usar el consumo real.
clasificacion_referencia as (
    select id_con_catalogo, id_cc_catalogo, min(id_con_presupuesto_clasifica) id_con_presupuesto_clasifica
    from con_presupuesto
    where id_con_periodo = p_id_con_periodo
    group by id_con_catalogo, id_cc_catalogo
),
presupuesto_mensual as (
    select p.id_con_catalogo, p.id_cc_catalogo, p.id_con_presupuesto_clasifica,
           p.id_periodo, sum(coalesce(p.importe_ml, 0)) importe_presupuesto
    from con_presupuesto p
    inner join con_catalogo c on c.id = p.id_con_catalogo and coalesce(c.presupuestal, false) = true
    where p.id_con_periodo = p_id_con_periodo
      and (p_id_con_presupuesto_clasifica is null or p.id_con_presupuesto_clasifica = p_id_con_presupuesto_clasifica)
      and (p_id_cc_catalogo is null or p.id_cc_catalogo = p_id_cc_catalogo)
    group by p.id_con_catalogo, p.id_cc_catalogo, p.id_con_presupuesto_clasifica, p.id_periodo
),
real_mensual as (
    -- El real se obtiene de las polizas para que cada importe sea trazable
    -- hasta su partida contable en fn_presupuesto_analizador_movimientos.
    select d.id_con_catalogo,
           coalesce(d.id_cc_catalogo, e.id_cc_catalogo) id_cc_catalogo,
           e.id_periodo,
           sum(coalesce(d.cargo, 0) - coalesce(d.abono, 0)) importe_real
    from con_poliza_detalle d
    inner join con_poliza_encabezado e on e.id = d.id_con_poliza_encabezado
    inner join con_catalogo c on c.id = d.id_con_catalogo and coalesce(c.presupuestal, false) = true
    inner join con_periodo ejercicio on ejercicio.id = p_id_con_periodo
    where extract(year from e.fecha) = ejercicio.ejercicio::integer
      and (p_id_cc_catalogo is null or coalesce(d.id_cc_catalogo, e.id_cc_catalogo) = p_id_cc_catalogo)
    group by d.id_con_catalogo, coalesce(d.id_cc_catalogo, e.id_cc_catalogo), e.id_periodo
),
dimensiones as (
    select id_con_catalogo, id_cc_catalogo, id_con_presupuesto_clasifica from presupuesto_mensual
    union
    select r.id_con_catalogo, r.id_cc_catalogo, cr.id_con_presupuesto_clasifica
    from real_mensual r
    left join clasificacion_referencia cr on cr.id_con_catalogo = r.id_con_catalogo and cr.id_cc_catalogo = r.id_cc_catalogo
),
mensual as (
    select d.id_con_catalogo, d.id_cc_catalogo, d.id_con_presupuesto_clasifica, m.mes,
           coalesce(pm.importe_presupuesto, 0)::numeric importe_presupuesto,
           coalesce(rm.importe_real, 0)::numeric importe_real
    from dimensiones d
    cross join generate_series(1, 12) m(mes)
    left join periodos_mes ppm on ppm.mes = m.mes
    left join presupuesto_mensual pm on pm.id_con_catalogo = d.id_con_catalogo
        and pm.id_cc_catalogo = d.id_cc_catalogo
        and pm.id_con_presupuesto_clasifica is not distinct from d.id_con_presupuesto_clasifica
        and pm.id_periodo = ppm.id
    left join real_mensual rm on rm.id_con_catalogo = d.id_con_catalogo
        and rm.id_cc_catalogo = d.id_cc_catalogo and rm.id_periodo = ppm.id
),
partidas_base as (
    select m.id_con_catalogo, m.id_cc_catalogo, m.id_con_presupuesto_clasifica,
           coalesce(pc.descripcion, 'Sin clasificacion') clasifica,
           c.cuenta, c.descripcion, cc.descripcion centro_costo,
           sum(case when (upper(p_vista) = 'MENSUAL' and m.mes = p.mes_corte) or (upper(p_vista) <> 'MENSUAL' and m.mes <= p.mes_corte) then m.importe_presupuesto else 0 end)::numeric importe_presupuesto,
           sum(case when (upper(p_vista) = 'MENSUAL' and m.mes = p.mes_corte) or (upper(p_vista) <> 'MENSUAL' and m.mes <= p.mes_corte) then m.importe_real else 0 end)::numeric importe_real,
           jsonb_agg(jsonb_build_object(
               'mes', m.mes,
               'importePresupuesto', m.importe_presupuesto,
               'importeReal', m.importe_real,
               'importeSaldo', m.importe_presupuesto - m.importe_real
           ) order by m.mes) mensual
    from mensual m
    cross join parametros p
    left join con_catalogo c on c.id = m.id_con_catalogo
    left join cc_catalogo cc on cc.id = m.id_cc_catalogo
    left join con_presupuesto_clasifica pc on pc.id = m.id_con_presupuesto_clasifica
    where (p_cuenta is null or c.cuenta ilike '%' || p_cuenta || '%')
      and (p_descripcion is null or c.descripcion ilike '%' || p_descripcion || '%')
    group by m.id_con_catalogo, m.id_cc_catalogo, m.id_con_presupuesto_clasifica, pc.descripcion, c.cuenta, c.descripcion, cc.descripcion
),
partidas_estado as (
    select b.*, (b.importe_presupuesto - b.importe_real)::numeric importe_saldo,
           case when b.importe_presupuesto = 0 and b.importe_real <> 0 then null
                when b.importe_presupuesto = 0 then 0
                else round((b.importe_real / b.importe_presupuesto) * 100, 2) end porcentaje_ejercido,
           case when b.importe_presupuesto = 0 and b.importe_real <> 0 then 'SIN_PRESUPUESTO'
                when b.importe_presupuesto - b.importe_real < 0 then 'SOBREPRESUPUESTO'
                when b.importe_presupuesto > 0 and b.importe_real / b.importe_presupuesto > .90 then 'RIESGO'
                when b.importe_presupuesto > 0 and b.importe_real / b.importe_presupuesto > .70 then 'VIGILANCIA'
                else 'DISPONIBLE' end estado
    from partidas_base b
),
filtradas as (
    select * from partidas_estado
    where coalesce(nullif(upper(p_estado), ''), 'TODOS') = 'TODOS'
       or estado = upper(p_estado)
),
totales as (
    select coalesce(sum(importe_presupuesto),0)::numeric importe_presupuesto,
           coalesce(sum(importe_real),0)::numeric importe_real,
           coalesce(sum(importe_saldo),0)::numeric importe_saldo,
           count(*) filter (where estado in ('VIGILANCIA', 'RIESGO', 'SOBREPRESUPUESTO', 'SIN_PRESUPUESTO')) partidas_atencion,
           count(*) total_registros
    from filtradas
),
paginadas as (
    select f.* from filtradas f cross join parametros p
    order by case f.estado when 'SOBREPRESUPUESTO' then 1 when 'SIN_PRESUPUESTO' then 2 when 'RIESGO' then 3 when 'VIGILANCIA' then 4 else 5 end,
             f.importe_saldo asc, f.cuenta
    limit (select tamano from parametros)
    offset (select (pagina - 1) * tamano from parametros)
)
select jsonb_build_object(
    'resumen', (select jsonb_build_object(
        'importePresupuesto', importe_presupuesto,
        'importeReal', importe_real,
        'importeSaldo', importe_saldo,
        'porcentajeEjercido', case when importe_presupuesto = 0 then null else round((importe_real / importe_presupuesto) * 100, 2) end,
        'partidasAtencion', partidas_atencion
    ) from totales),
    'partidas', coalesce((select jsonb_agg(jsonb_build_object(
        'idConCatalogo', id_con_catalogo, 'idCcCatalogo', id_cc_catalogo,
        'idConPresupuestoClasifica', id_con_presupuesto_clasifica,
        'clasifica', clasifica, 'cuenta', cuenta, 'descripcion', descripcion,
        'centroCosto', centro_costo, 'importePresupuesto', importe_presupuesto,
        'importeReal', importe_real, 'importeSaldo', importe_saldo,
        'porcentajeEjercido', porcentaje_ejercido, 'estado', estado, 'mensual', mensual
    )) from paginadas), '[]'::jsonb),
    'totales', (select jsonb_build_object('importePresupuesto', importe_presupuesto, 'importeReal', importe_real, 'importeSaldo', importe_saldo, 'porcentajeEjercido', case when importe_presupuesto = 0 then null else round((importe_real / importe_presupuesto) * 100, 2) end, 'totalRegistros', total_registros) from totales)
);
$$;
