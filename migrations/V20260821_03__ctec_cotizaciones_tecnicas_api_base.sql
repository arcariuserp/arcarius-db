-- CTEC: funciones de consulta y validacion para la API base.
-- Prerrequisitos:
--   V20260821_01__ctec_cotizaciones_tecnicas_modelo.sql
--   V20260821_02__ctec_cotizaciones_tecnicas_integridad.sql
-- Compatibilidad: PostgreSQL 13 o superior.

begin;

create schema if not exists ventas;

create function ventas.ctec_doc_venta_propuesta_plantillas()
returns jsonb
language sql
stable
security invoker
set search_path = public, ventas, pg_temp
as $function$
    select coalesce(
        jsonb_agg(
            jsonb_build_object(
                'id', plantilla.id,
                'codigo', plantilla.codigo,
                'descripcion', plantilla.descripcion,
                'contenido_configuracion', plantilla.contenido_configuracion,
                'secciones', coalesce((
                    select jsonb_agg(
                        jsonb_build_object(
                            'id', seccion.id,
                            'codigo', seccion.codigo,
                            'titulo', seccion.titulo,
                            'orden', seccion.orden,
                            'visible', seccion.visible,
                            'obligatorio', seccion.obligatorio,
                            'contenido_base', seccion.contenido_base
                        ) order by seccion.orden
                    )
                      from public.doc_venta_propuesta_plantilla_seccion seccion
                     where seccion.id_doc_venta_propuesta_plantilla = plantilla.id
                ), '[]'::jsonb)
            ) order by plantilla.descripcion
        ),
        '[]'::jsonb
    )
      from public.doc_venta_propuesta_plantilla plantilla
     where plantilla.activo;
$function$;

create function ventas.ctec_doc_venta_propuesta_versiones(
    p_id_doc_venta_encabezado bigint
) returns jsonb
language sql
stable
security invoker
set search_path = public, ventas, pg_temp
as $function$
    select coalesce(
        jsonb_agg(
            jsonb_build_object(
                'id', version_emitida.id,
                'revision', version_emitida.revision,
                'revision_texto', 'Rev. ' || lpad(version_emitida.revision::text, 2, '0'),
                'fecha_emision', version_emitida.fecha_emision,
                'id_rh_empleado_emision', version_emitida.id_rh_empleado_emision,
                'hash_documento', version_emitida.hash_documento,
                'id_archivo_pdf', (
                    select archivo.id
                      from public.doc_venta_propuesta_archivo archivo
                     where archivo.id_doc_venta_propuesta_version = version_emitida.id
                       and archivo.tipo = 'PDF_EMITIDO'
                     limit 1
                ),
                'envios', coalesce((
                    select jsonb_agg(
                        jsonb_build_object(
                            'id', envio.id,
                            'fecha_envio', envio.fecha_envio,
                            'id_rh_empleado_envio', envio.id_rh_empleado_envio,
                            'medio_envio', envio.medio_envio,
                            'destinatarios', envio.destinatarios,
                            'exitoso', envio.exitoso,
                            'respuesta', envio.respuesta
                        ) order by envio.fecha_envio desc
                    )
                      from public.doc_venta_propuesta_version_envio envio
                     where envio.id_doc_venta_propuesta_version = version_emitida.id
                ), '[]'::jsonb)
            ) order by version_emitida.revision desc
        ),
        '[]'::jsonb
    )
      from public.doc_venta_propuesta_version version_emitida
      join public.doc_venta_propuesta propuesta
        on propuesta.id = version_emitida.id_doc_venta_propuesta
     where propuesta.id_doc_venta_encabezado = p_id_doc_venta_encabezado;
$function$;

create function ventas.ctec_doc_venta_propuesta_obtener(
    p_id_doc_venta_encabezado bigint
) returns jsonb
language sql
stable
security invoker
set search_path = public, ventas, pg_temp
as $function$
    select coalesce((
        select jsonb_build_object(
            'habilitada', exists (
                select 1
                  from public.doc_venta_propuesta_doc_tipo configuracion
                 where configuracion.id_doc_tipo = encabezado.id_doc_tipo
                   and configuracion.activo
            ),
            'documento', jsonb_build_object(
                'id', encabezado.id,
                'id_doc_tipo', encabezado.id_doc_tipo,
                'id_doc_estatus', encabezado.id_doc_estatus,
                'estatus', estatus.descripcion,
                'folio', encabezado.folio,
                'fecha', encabezado.fecha,
                'dias', encabezado.dias,
                'id_fin_moneda', encabezado.id_fin_moneda,
                'tc_general', encabezado.tc_general,
                'id_rh_empleado', encabezado.id_rh_empleado
            ),
            'propuesta', (
                select jsonb_build_object(
                    'id', propuesta.id,
                    'id_doc_venta_encabezado', propuesta.id_doc_venta_encabezado,
                    'id_doc_venta_propuesta_plantilla', propuesta.id_doc_venta_propuesta_plantilla,
                    'plantilla', plantilla.descripcion,
                    'tipo', propuesta.tipo,
                    'titulo', propuesta.titulo,
                    'asunto', propuesta.asunto,
                    'revision_actual', propuesta.revision_actual,
                    'revision_texto', 'Rev. ' || lpad(propuesta.revision_actual::text, 2, '0'),
                    'fecha_emision', propuesta.fecha_emision,
                    'fecha_vigencia', propuesta.fecha_vigencia,
                    'id_rh_empleado_responsable', propuesta.id_rh_empleado_responsable,
                    'observaciones', propuesta.observaciones,
                    'requiere_nueva_revision', propuesta.requiere_nueva_revision,
                    'version', propuesta.version,
                    'secciones', coalesce((
                        select jsonb_agg(
                            jsonb_build_object(
                                'id', seccion.id,
                                'codigo', seccion.codigo,
                                'titulo', seccion.titulo,
                                'orden', seccion.orden,
                                'visible', seccion.visible,
                                'obligatorio', seccion.obligatorio,
                                'contenido', seccion.contenido
                            ) order by seccion.orden
                        )
                          from public.doc_venta_propuesta_seccion seccion
                         where seccion.id_doc_venta_propuesta = propuesta.id
                    ), '[]'::jsonb),
                    'condiciones_pago', coalesce((
                        select jsonb_agg(
                            jsonb_build_object(
                                'id', condicion.id,
                                'descripcion', condicion.descripcion,
                                'porcentaje', condicion.porcentaje,
                                'importe', condicion.importe,
                                'orden', condicion.orden,
                                'observaciones', condicion.observaciones
                            ) order by condicion.orden
                        )
                          from public.doc_venta_propuesta_condicion_pago condicion
                         where condicion.id_doc_venta_propuesta = propuesta.id
                    ), '[]'::jsonb),
                    'versiones', ventas.ctec_doc_venta_propuesta_versiones(
                        propuesta.id_doc_venta_encabezado
                    )
                )
                  from public.doc_venta_propuesta propuesta
                  left join public.doc_venta_propuesta_plantilla plantilla
                    on plantilla.id = propuesta.id_doc_venta_propuesta_plantilla
                 where propuesta.id_doc_venta_encabezado = encabezado.id
            )
        )
          from public.doc_venta_encabezado encabezado
          join public.doc_estatus estatus
            on estatus.id = encabezado.id_doc_estatus
         where encabezado.id = p_id_doc_venta_encabezado
    ), '{}'::jsonb);
$function$;

create function ventas.ctec_doc_venta_propuesta_partidas(
    p_id_doc_venta_encabezado bigint
) returns jsonb
language sql
stable
security invoker
set search_path = public, ventas, pg_temp
as $function$
    select coalesce(
        jsonb_agg(
            jsonb_build_object(
                'id_doc_venta_detalle', detalle.id,
                'codigo', detalle.codigo,
                'descripcion', detalle.descripcion,
                'cantidad', detalle.cantidad,
                'precio', detalle.precio,
                'descuento', detalle.descuento,
                'descuento_general', detalle.descuento_general,
                'importe', detalle.importe,
                'impuesto', coalesce((
                    select sum(impuesto.importe)
                      from public.doc_venta_detalle_impuesto impuesto
                     where impuesto.id_doc_venta_detalle = detalle.id
                ), 0),
                'configuracion', case
                    when detalle_propuesta.id is null then null
                    else jsonb_build_object(
                        'id', detalle_propuesta.id,
                        'titulo', detalle_propuesta.titulo,
                        'orden', detalle_propuesta.orden,
                        'incluir_en_propuesta', detalle_propuesta.incluir_en_propuesta,
                        'incluir_ficha_tecnica', detalle_propuesta.incluir_ficha_tecnica,
                        'descripcion_tecnica', detalle_propuesta.descripcion_tecnica,
                        'especificaciones', coalesce((
                            select jsonb_agg(
                                jsonb_build_object(
                                    'id', especificacion.id,
                                    'seccion', especificacion.seccion,
                                    'campo', especificacion.campo,
                                    'valor', especificacion.valor,
                                    'unidad', especificacion.unidad,
                                    'orden', especificacion.orden
                                ) order by especificacion.orden, especificacion.id
                            )
                              from public.doc_venta_detalle_propuesta_especificacion especificacion
                             where especificacion.id_doc_venta_detalle_propuesta = detalle_propuesta.id
                        ), '[]'::jsonb)
                    )
                end
            ) order by coalesce(detalle_propuesta.orden, detalle.partida, detalle.id)
        ),
        '[]'::jsonb
    )
      from public.doc_venta_detalle detalle
      left join public.doc_venta_propuesta propuesta
        on propuesta.id_doc_venta_encabezado = detalle.id_doc_venta_encabezado
      left join public.doc_venta_detalle_propuesta detalle_propuesta
        on detalle_propuesta.id_doc_venta_propuesta = propuesta.id
       and detalle_propuesta.id_doc_venta_detalle = detalle.id
     where detalle.id_doc_venta_encabezado = p_id_doc_venta_encabezado
       and not coalesce(detalle.eliminar, false);
$function$;

create function ventas.ctec_doc_venta_propuesta_validar(
    p_id_doc_venta_encabezado bigint
) returns jsonb
language sql
stable
security invoker
set search_path = public, ventas, pg_temp
as $function$
    with propuesta as (
        select registro.id
          from public.doc_venta_propuesta registro
         where registro.id_doc_venta_encabezado = p_id_doc_venta_encabezado
    ), errores as (
        select 'PROPUESTA_NO_EXISTE'::text as codigo,
               'No existe una propuesta tecnica para el documento.'::text as mensaje
         where not exists (select 1 from propuesta)
        union all
        select 'SIN_PARTIDAS'::text,
               'La propuesta debe incluir al menos una partida vigente.'::text
         where exists (select 1 from propuesta)
           and not exists (
               select 1
                 from public.doc_venta_detalle detalle
                 join public.doc_venta_detalle_propuesta configuracion
                   on configuracion.id_doc_venta_detalle = detalle.id
                  and configuracion.incluir_en_propuesta
                where detalle.id_doc_venta_encabezado = p_id_doc_venta_encabezado
                  and not coalesce(detalle.eliminar, false)
           )
        union all
        select 'SECCION_OBLIGATORIA'::text,
               'La seccion obligatoria ' || seccion.titulo || ' no tiene contenido.'
          from public.doc_venta_propuesta_seccion seccion
          join propuesta on propuesta.id = seccion.id_doc_venta_propuesta
         where seccion.visible
           and seccion.obligatorio
           and (
               seccion.contenido is null
               or seccion.contenido in ('{}'::jsonb, '[]'::jsonb, 'null'::jsonb)
           )
        union all
        select 'CONDICIONES_PAGO'::text,
               'Las condiciones de pago deben usar un solo modo y sumar 100% cuando son porcentajes.'::text
          from propuesta
         where not ventas.ctec_doc_venta_propuesta_pago_valido(propuesta.id)
    )
    select jsonb_build_object(
        'valido', count(*) = 0,
        'errores', coalesce(
            jsonb_agg(jsonb_build_object('codigo', codigo, 'mensaje', mensaje))
                filter (where codigo is not null),
            '[]'::jsonb
        )
    )
      from errores;
$function$;

comment on function ventas.ctec_doc_venta_propuesta_plantillas() is
    'CTEC: plantillas activas y sus secciones para la API de propuestas tecnicas.';
comment on function ventas.ctec_doc_venta_propuesta_obtener(bigint) is
    'CTEC: carga el encabezado editable, secciones, pagos y versiones de una propuesta.';
comment on function ventas.ctec_doc_venta_propuesta_partidas(bigint) is
    'CTEC: partidas economicas vigentes con su configuracion y ficha tecnica.';
comment on function ventas.ctec_doc_venta_propuesta_versiones(bigint) is
    'CTEC: historial inmutable de revisiones, PDF y envios.';
comment on function ventas.ctec_doc_venta_propuesta_validar(bigint) is
    'CTEC: validaciones estructurales previas a emitir una propuesta.';

commit;
