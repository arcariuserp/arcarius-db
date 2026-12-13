/*
Devuelve los enlaces del componente documental completo, incluyendo convergencias, sin ciclos ni duplicados.
*/

create function sp_doc_relacion_diagrama(numeroventa bigint, numerocompra bigint, numerofinanza bigint, numerogasto bigint, numeromtto bigint) returns character varying[]
	stable
	language sql
as $$
with recursive
parametro as (
    select
        case
            when coalesce(numeroventa, -1) > 0 then 'VENTA'
            when coalesce(numerocompra, -1) > 0 then 'COMPRA'
            when coalesce(numerofinanza, -1) > 0 then 'FINANZA'
            when coalesce(numerogasto, -1) > 0 then 'GASTO'
            when coalesce(numeromtto, -1) > 0 then 'MANTENIMIENTO'
        end::varchar as modulo,
        case
            when coalesce(numeroventa, -1) > 0 then numeroventa
            when coalesce(numerocompra, -1) > 0 then numerocompra
            when coalesce(numerofinanza, -1) > 0 then numerofinanza
            when coalesce(numerogasto, -1) > 0 then numerogasto
            when coalesce(numeromtto, -1) > 0 then numeromtto
        end as documento_id
),
nodos(modulo, documento_id) as (
    select parametro.modulo, parametro.documento_id
    from parametro
    where parametro.modulo is not null
      and parametro.documento_id > 0

    union

    select
        case
            when enlace.origen_modulo = nodo.modulo
             and enlace.origen_id = nodo.documento_id
                then enlace.destino_modulo
            else enlace.origen_modulo
        end as modulo,
        case
            when enlace.origen_modulo = nodo.modulo
             and enlace.origen_id = nodo.documento_id
                then enlace.destino_id
            else enlace.origen_id
        end as documento_id
    from nodos nodo
    inner join vw_doc_trazabilidad_enlace enlace
        on (enlace.origen_modulo = nodo.modulo
            and enlace.origen_id = nodo.documento_id)
        or (enlace.destino_modulo = nodo.modulo
            and enlace.destino_id = nodo.documento_id)
),
enlaces as (
    select distinct
        enlace.id_relacion,
        enlace.origen_modulo,
        enlace.origen_id,
        enlace.destino_modulo,
        enlace.destino_id
    from vw_doc_trazabilidad_enlace enlace
    inner join nodos nodo
        on nodo.modulo = enlace.origen_modulo
       and nodo.documento_id = enlace.origen_id
),
configuracion as (
    select (
        select cfg_documento.valor
        from cfg_documento
        where cfg_documento.id = 203
        limit 1
    ) as id_tipo_requisicion
),
enlaces_identificados as (
    select
        case enlace.origen_modulo
            when 'VENTA' then 'V' || enlace.origen_id
            when 'COMPRA' then
                case
                    when compra_origen.id_doc_tipo = 1111 then 'P'
                    when compra_origen.id_doc_tipo = configuracion.id_tipo_requisicion then 'R'
                    else 'C'
                end || enlace.origen_id
            when 'FINANZA' then 'F' || enlace.origen_id
            when 'GASTO' then 'G' || enlace.origen_id
            when 'MANTENIMIENTO' then 'M' || enlace.origen_id
            when 'LOGISTICA' then 'L' || enlace.origen_id
        end as origen_clave,
        case enlace.destino_modulo
            when 'VENTA' then 'V' || enlace.destino_id
            when 'COMPRA' then
                case
                    when compra_destino.id_doc_tipo = 1111 then 'P'
                    when compra_destino.id_doc_tipo = configuracion.id_tipo_requisicion then 'R'
                    else 'C'
                end || enlace.destino_id
            when 'FINANZA' then 'F' || enlace.destino_id
            when 'GASTO' then 'G' || enlace.destino_id
            when 'MANTENIMIENTO' then 'M' || enlace.destino_id
            when 'LOGISTICA' then 'L' || enlace.destino_id
        end as destino_clave
    from enlaces enlace
    cross join configuracion
    left join doc_compra_encabezado compra_origen
        on enlace.origen_modulo = 'COMPRA'
       and compra_origen.id = enlace.origen_id
    left join doc_compra_encabezado compra_destino
        on enlace.destino_modulo = 'COMPRA'
       and compra_destino.id = enlace.destino_id
),
relaciones as (
    select distinct
        enlaces_identificados.origen_clave
        || '|'
        || enlaces_identificados.destino_clave as relacion
    from enlaces_identificados
    where enlaces_identificados.origen_clave is not null
      and enlaces_identificados.destino_clave is not null
)
select coalesce(
    array_agg(relaciones.relacion order by relaciones.relacion),
    array[]::varchar[]
)
from relaciones;
$$;

comment on function sp_doc_relacion_diagrama(bigint, bigint, bigint, bigint, bigint) is 'Devuelve los enlaces del componente documental completo, incluyendo convergencias, sin ciclos ni duplicados.';
