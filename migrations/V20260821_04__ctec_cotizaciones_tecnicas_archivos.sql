-- CTEC: consulta de imagenes, planos y anexos activos de una propuesta tecnica.
-- Prerrequisitos:
--   V20260821_01__ctec_cotizaciones_tecnicas_modelo.sql
--   V20260821_02__ctec_cotizaciones_tecnicas_integridad.sql
--   V20260821_03__ctec_cotizaciones_tecnicas_api_base.sql
-- Compatibilidad: PostgreSQL 13 o superior.

begin;

create schema if not exists ventas;

create function ventas.ctec_doc_venta_propuesta_archivos(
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
                'id', archivo.id,
                'id_doc_venta_detalle', archivo.id_doc_venta_detalle,
                'tipo', archivo.tipo,
                'nombre_archivo', archivo.nombre_archivo,
                'mime_type', archivo.mime_type,
                'extension', archivo.extension,
                'tamanio_bytes', archivo.tamanio_bytes,
                'hash_archivo', archivo.hash_archivo,
                'orden', archivo.orden,
                'visible_en_pdf', archivo.visible_en_pdf,
                'fecha_registro', archivo.fecha_registro,
                'partida', case
                    when detalle.id is null then null
                    else jsonb_build_object(
                        'id', detalle.id,
                        'codigo', detalle.codigo,
                        'descripcion', detalle.descripcion
                    )
                end
            ) order by archivo.orden, archivo.id
        ),
        '[]'::jsonb
    )
      from public.doc_venta_propuesta_archivo archivo
      join public.doc_venta_propuesta propuesta
        on propuesta.id = archivo.id_doc_venta_propuesta
      left join public.doc_venta_detalle detalle
        on detalle.id = archivo.id_doc_venta_detalle
     where propuesta.id_doc_venta_encabezado = p_id_doc_venta_encabezado
       and archivo.activo
       and archivo.tipo <> 'PDF_EMITIDO';
$function$;

comment on function ventas.ctec_doc_venta_propuesta_archivos(bigint) is
    'CTEC: metadatos de imagenes, planos y anexos activos, sin exponer el contenido bytea.';

commit;
