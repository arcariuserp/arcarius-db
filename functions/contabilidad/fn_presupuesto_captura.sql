/*
  Genera los doce renglones de captura para una cuenta presupuestal.
  Los meses sin registro en con_presupuesto se devuelven con id negativo
  e importes en cero; al guardar se crean los registros faltantes.
*/
create or replace function contabilidad.fn_presupuesto_captura(
    p_id_con_periodo bigint,
    p_id_cc_catalogo bigint,
    p_id_con_catalogo bigint,
    p_id_rh_departamento bigint default null,
    p_id_con_presupuesto_clasifica bigint default null,
    p_id_fin_moneda bigint default null,
    p_id_crm_proyecto bigint default null
) returns table (
    id bigint,
    id_periodo bigint,
    periodo varchar,
    importe_ml numeric,
    importe_me numeric
)
language sql
stable
as $$
    select
        coalesce(min(p.id), per.id * -1)::bigint id,
        per.id::bigint id_periodo,
        per.descripcion::varchar periodo,
        coalesce(sum(p.importe_ml), 0)::numeric importe_ml,
        coalesce(sum(p.importe_me), 0)::numeric importe_me
    from periodo per
    left join con_presupuesto p on p.id_periodo = per.id
        and p.id_con_periodo = p_id_con_periodo
        and p.id_cc_catalogo = p_id_cc_catalogo
        and p.id_con_catalogo = p_id_con_catalogo
        and p.id_rh_departamento is not distinct from p_id_rh_departamento
        and p.id_con_presupuesto_clasifica is not distinct from p_id_con_presupuesto_clasifica
        and p.id_fin_moneda is not distinct from p_id_fin_moneda
        and p.id_crm_proyecto is not distinct from p_id_crm_proyecto
    where per.id between 1 and 12
    group by per.id, per.descripcion
    order by per.id;
$$;
