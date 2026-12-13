-- CTEC: imagenes contextualizadas por seccion para propuestas tecnicas.
-- Identificador del desarrollo: CTEC_IMAGEN_SECCION.
-- Prerrequisitos:
--   V20260821_01__ctec_cotizaciones_tecnicas_modelo.sql
--   V20260821_04__ctec_cotizaciones_tecnicas_archivos.sql
-- Compatibilidad: PostgreSQL 13 o superior.
--
-- Las tablas permanecen en public y las funciones en ventas.
-- No se utilizan eliminaciones en cascada.

begin;

create schema if not exists ventas;

alter table public.doc_venta_propuesta_archivo
    add column id_doc_venta_propuesta_seccion bigint
        references public.doc_venta_propuesta_seccion (id),
    add column pie_imagen varchar(500);

alter table public.doc_venta_propuesta_archivo
    add constraint ck_doc_venta_propuesta_archivo_ubicacion_unica
        check (num_nonnulls(
            id_doc_venta_detalle,
            id_doc_venta_propuesta_seccion
        ) <= 1),
    add constraint ck_doc_venta_propuesta_archivo_pdf_sin_seccion
        check (
            tipo <> 'PDF_EMITIDO'
            or id_doc_venta_propuesta_seccion is null
        );

create index ix_doc_venta_propuesta_archivo_seccion
    on public.doc_venta_propuesta_archivo
    (id_doc_venta_propuesta_seccion, orden)
    where id_doc_venta_propuesta_seccion is not null and activo;

create function ventas.ctec_doc_venta_propuesta_archivo_validar_ubicacion()
returns trigger
language plpgsql
security invoker
set search_path = public, ventas, pg_temp
as $function$
begin
    if num_nonnulls(
        new.id_doc_venta_detalle,
        new.id_doc_venta_propuesta_seccion
    ) > 1 then
        raise exception
            'CTEC: un archivo puede relacionarse con una seccion o una partida, no con ambas.';
    end if;

    if new.id_doc_venta_propuesta_seccion is not null
       and not exists (
           select 1
             from public.doc_venta_propuesta_seccion seccion
            where seccion.id = new.id_doc_venta_propuesta_seccion
              and seccion.id_doc_venta_propuesta = new.id_doc_venta_propuesta
       ) then
        raise exception
            'CTEC: la seccion seleccionada no pertenece a la propuesta del archivo.';
    end if;

    if new.id_doc_venta_detalle is not null
       and not exists (
           select 1
             from public.doc_venta_propuesta propuesta
             join public.doc_venta_detalle detalle
               on detalle.id_doc_venta_encabezado = propuesta.id_doc_venta_encabezado
            where propuesta.id = new.id_doc_venta_propuesta
              and detalle.id = new.id_doc_venta_detalle
              and not coalesce(detalle.eliminar, false)
       ) then
        raise exception
            'CTEC: la partida seleccionada no pertenece al documento de la propuesta.';
    end if;

    if new.tipo = 'PDF_EMITIDO'
       and new.id_doc_venta_propuesta_seccion is not null then
        raise exception
            'CTEC: un PDF emitido no puede asociarse a una seccion editable.';
    end if;

    new.pie_imagen := nullif(trim(coalesce(new.pie_imagen, '')), '');
    return new;
end;
$function$;

create trigger tr_ctec_doc_venta_propuesta_archivo_ubicacion
before insert or update of
    id_doc_venta_propuesta,
    id_doc_venta_detalle,
    id_doc_venta_propuesta_seccion,
    tipo,
    pie_imagen
on public.doc_venta_propuesta_archivo
for each row
execute function ventas.ctec_doc_venta_propuesta_archivo_validar_ubicacion();

create or replace function ventas.ctec_doc_venta_propuesta_archivos(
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
                'id_doc_venta_propuesta_seccion', archivo.id_doc_venta_propuesta_seccion,
                'tipo', archivo.tipo,
                'nombre_archivo', archivo.nombre_archivo,
                'pie_imagen', archivo.pie_imagen,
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
                end,
                'seccion_propuesta', case
                    when seccion.id is null then null
                    else jsonb_build_object(
                        'id', seccion.id,
                        'codigo', seccion.codigo,
                        'titulo', seccion.titulo,
                        'orden', seccion.orden
                    )
                end
            ) order by
                coalesce(seccion.orden, 2147483647),
                archivo.orden,
                archivo.id
        ),
        '[]'::jsonb
    )
      from public.doc_venta_propuesta_archivo archivo
      join public.doc_venta_propuesta propuesta
        on propuesta.id = archivo.id_doc_venta_propuesta
      left join public.doc_venta_detalle detalle
        on detalle.id = archivo.id_doc_venta_detalle
      left join public.doc_venta_propuesta_seccion seccion
        on seccion.id = archivo.id_doc_venta_propuesta_seccion
     where propuesta.id_doc_venta_encabezado = p_id_doc_venta_encabezado
       and archivo.activo
       and archivo.tipo <> 'PDF_EMITIDO';
$function$;

comment on column public.doc_venta_propuesta_archivo.id_doc_venta_propuesta_seccion is
    'CTEC: seccion narrativa junto a la cual se imprime la imagen o plano.';
comment on column public.doc_venta_propuesta_archivo.pie_imagen is
    'CTEC: texto breve que se imprime debajo de una imagen en la propuesta.';
comment on function ventas.ctec_doc_venta_propuesta_archivo_validar_ubicacion() is
    'CTEC: valida que una imagen pertenezca a una sola ubicacion de su propuesta.';

commit;
