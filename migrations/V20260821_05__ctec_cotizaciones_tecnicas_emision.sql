-- CTEC: snapshot y validacion integral para emitir cotizaciones tecnicas.
-- Identificador del desarrollo: CTEC.
-- Prerrequisitos:
--   V20260821_01__ctec_cotizaciones_tecnicas_modelo.sql
--   V20260821_02__ctec_cotizaciones_tecnicas_integridad.sql
--   V20260821_03__ctec_cotizaciones_tecnicas_api_base.sql
--   V20260821_04__ctec_cotizaciones_tecnicas_archivos.sql
-- Compatibilidad: PostgreSQL 13 o superior.
--
-- La plantilla seleccionada debe configurar el reporte Jasper de esta forma:
--   {"id_rpt_encabezado": 123}

begin;

create schema if not exists ventas;

create function ventas.ctec_doc_venta_propuesta_reporte_configuracion(
    p_id_doc_venta_encabezado bigint
) returns jsonb
language sql
stable
security invoker
set search_path = public, ventas, pg_temp
as $function$
    select coalesce((
        select jsonb_build_object(
            'id_doc_venta_propuesta_plantilla', plantilla.id,
            'plantilla', plantilla.descripcion,
            'id_rpt_encabezado', case
                when plantilla.contenido_configuracion ->> 'id_rpt_encabezado'
                     ~ '^[1-9][0-9]*$'
                then (plantilla.contenido_configuracion ->> 'id_rpt_encabezado')::bigint
                else null
            end,
            'reporte', reporte.descripcion,
            'configurado', reporte.id is not null
        )
          from public.doc_venta_propuesta propuesta
          join public.doc_venta_propuesta_plantilla plantilla
            on plantilla.id = propuesta.id_doc_venta_propuesta_plantilla
          left join public.rpt_encabezado reporte
            on reporte.id = case
                when plantilla.contenido_configuracion ->> 'id_rpt_encabezado'
                     ~ '^[1-9][0-9]*$'
                then (plantilla.contenido_configuracion ->> 'id_rpt_encabezado')::bigint
                else null
            end
         where propuesta.id_doc_venta_encabezado = p_id_doc_venta_encabezado
    ), jsonb_build_object(
        'id_doc_venta_propuesta_plantilla', null,
        'plantilla', null,
        'id_rpt_encabezado', null,
        'reporte', null,
        'configurado', false
    ));
$function$;

create function ventas.ctec_doc_venta_propuesta_emitir_validar(
    p_id_doc_venta_encabezado bigint
) returns jsonb
language sql
stable
security invoker
set search_path = public, ventas, pg_temp
as $function$
    with validacion_base as (
        select ventas.ctec_doc_venta_propuesta_validar(
            p_id_doc_venta_encabezado
        ) as resultado
    ), errores as (
        select error
          from validacion_base,
               lateral jsonb_array_elements(resultado -> 'errores') error
        union all
        select jsonb_build_object(
            'codigo', 'CONDICIONES_PAGO_REQUERIDAS',
            'mensaje', 'La propuesta debe incluir al menos una condicion de pago.'
        )
         where exists (
             select 1
               from public.doc_venta_propuesta propuesta
              where propuesta.id_doc_venta_encabezado = p_id_doc_venta_encabezado
         )
           and not exists (
               select 1
                 from public.doc_venta_propuesta propuesta
                 join public.doc_venta_propuesta_condicion_pago condicion
                   on condicion.id_doc_venta_propuesta = propuesta.id
                where propuesta.id_doc_venta_encabezado = p_id_doc_venta_encabezado
           )
        union all
        select jsonb_build_object(
            'codigo', 'CONDICIONES_PAGO_IMPORTE',
            'mensaje', 'La suma de las condiciones por importe debe coincidir con el total vigente del documento.'
        )
          from public.doc_venta_propuesta propuesta
          join public.doc_venta_propuesta_condicion_pago condicion
            on condicion.id_doc_venta_propuesta = propuesta.id
         where propuesta.id_doc_venta_encabezado = p_id_doc_venta_encabezado
         group by propuesta.id
        having count(*) = count(condicion.importe)
           and round(sum(condicion.importe), 2) <>
               round((
                   select coalesce(sum(
                       detalle.importe + coalesce((
                           select sum(impuesto.importe)
                             from public.doc_venta_detalle_impuesto impuesto
                            where impuesto.id_doc_venta_detalle = detalle.id
                       ), 0)
                   ), 0)
                     from public.doc_venta_detalle detalle
                    where detalle.id_doc_venta_encabezado = p_id_doc_venta_encabezado
                      and not coalesce(detalle.eliminar, false)
               ), 2)
        union all
        select jsonb_build_object(
            'codigo', 'REPORTE_NO_CONFIGURADO',
            'mensaje', 'La plantilla debe configurar un reporte Jasper valido en contenido_configuracion.id_rpt_encabezado.'
        )
         where not coalesce((
             ventas.ctec_doc_venta_propuesta_reporte_configuracion(
                 p_id_doc_venta_encabezado
             ) ->> 'configurado'
         )::boolean, false)
    )
    select jsonb_build_object(
        'valido', count(*) = 0,
        'errores', coalesce(jsonb_agg(error), '[]'::jsonb),
        'reporte', ventas.ctec_doc_venta_propuesta_reporte_configuracion(
            p_id_doc_venta_encabezado
        )
    )
      from errores;
$function$;

create function ventas.ctec_doc_venta_propuesta_snapshot(
    p_id_doc_venta_encabezado bigint
) returns jsonb
language sql
stable
security invoker
set search_path = public, ventas, pg_temp
as $function$
    select coalesce((
        select jsonb_build_object(
            'identificador', 'CTEC',
            'generado_en', current_timestamp,
            'documento', to_jsonb(encabezado),
            'total_documento', (
                select coalesce(sum(
                    detalle.importe + coalesce((
                        select sum(impuesto.importe)
                          from public.doc_venta_detalle_impuesto impuesto
                         where impuesto.id_doc_venta_detalle = detalle.id
                    ), 0)
                ), 0)
                  from public.doc_venta_detalle detalle
                 where detalle.id_doc_venta_encabezado = encabezado.id
                   and not coalesce(detalle.eliminar, false)
            ),
            'cliente', (
                select to_jsonb(cliente)
                  from public.cliente cliente
                 where cliente.id = encabezado.id_cliente
            ),
            'propuesta', to_jsonb(propuesta),
            'plantilla', case
                when plantilla.id is null then null
                else to_jsonb(plantilla) - 'contenido_configuracion'
            end,
            'configuracion_reporte',
                ventas.ctec_doc_venta_propuesta_reporte_configuracion(encabezado.id),
            'secciones', coalesce((
                select jsonb_agg(to_jsonb(seccion) order by seccion.orden)
                  from public.doc_venta_propuesta_seccion seccion
                 where seccion.id_doc_venta_propuesta = propuesta.id
            ), '[]'::jsonb),
            'partidas', ventas.ctec_doc_venta_propuesta_partidas(encabezado.id),
            'condiciones_pago', coalesce((
                select jsonb_agg(to_jsonb(condicion) order by condicion.orden)
                  from public.doc_venta_propuesta_condicion_pago condicion
                 where condicion.id_doc_venta_propuesta = propuesta.id
            ), '[]'::jsonb),
            'archivos', ventas.ctec_doc_venta_propuesta_archivos(encabezado.id)
        )
          from public.doc_venta_encabezado encabezado
          join public.doc_venta_propuesta propuesta
            on propuesta.id_doc_venta_encabezado = encabezado.id
          left join public.doc_venta_propuesta_plantilla plantilla
            on plantilla.id = propuesta.id_doc_venta_propuesta_plantilla
         where encabezado.id = p_id_doc_venta_encabezado
    ), '{}'::jsonb);
$function$;

comment on function ventas.ctec_doc_venta_propuesta_reporte_configuracion(bigint) is
    'CTEC: obtiene el reporte Jasper configurado en la plantilla de la propuesta.';
comment on function ventas.ctec_doc_venta_propuesta_emitir_validar(bigint) is
    'CTEC: valida contenido y configuracion Jasper antes de una emision formal.';
comment on function ventas.ctec_doc_venta_propuesta_snapshot(bigint) is
    'CTEC: construye la fotografia JSON completa que se conserva por revision.';

commit;
