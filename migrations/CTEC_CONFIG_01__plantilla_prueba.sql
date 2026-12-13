-- CTEC: configuracion manual de una plantilla de propuesta tecnica de prueba.
-- Identificador del desarrollo: CTEC.
--
-- Este archivo NO es una migracion automatica: antes de ejecutarlo debe
-- reemplazarse v_id_doc_tipo con el tipo de cotizacion utilizado por el cliente.
-- v_id_rpt_encabezado puede permanecer NULL para probar captura y guardado;
-- vista previa y emision requieren un reporte Jasper valido.
--
-- Consultas de apoyo:
--   select id, descripcion, prefijo, modulo, id_rpt_encabezado
--     from public.doc_tipo
--    where modulo in (18, 47)
--    order by descripcion;
--
--   select id, descripcion
--     from public.rpt_encabezado
--    order by descripcion;

do $ctec_config$
declare
    v_id_doc_tipo bigint := 0;             -- OBLIGATORIO: reemplazar por el ID de la cotizacion.
    v_id_rpt_encabezado bigint := null;    -- OPCIONAL: reporte Jasper de propuesta tecnica.
    v_id_rh_empleado bigint := null;       -- OPCIONAL: empleado que registra la configuracion.
    v_id_plantilla bigint;
    v_configuracion jsonb;
begin
    if v_id_doc_tipo <= 0 or not exists (
        select 1
          from public.doc_tipo
         where id = v_id_doc_tipo
    ) then
        raise exception
            'CTEC: reemplace v_id_doc_tipo con un tipo de documento de venta valido.';
    end if;

    if v_id_rpt_encabezado is not null and not exists (
        select 1
          from public.rpt_encabezado
         where id = v_id_rpt_encabezado
    ) then
        raise exception
            'CTEC: el id_rpt_encabezado indicado no existe.';
    end if;

    if v_id_rh_empleado is not null and not exists (
        select 1
          from public.rh_empleado
         where id = v_id_rh_empleado
    ) then
        raise exception
            'CTEC: el empleado de registro indicado no existe.';
    end if;

    v_configuracion := case
        when v_id_rpt_encabezado is null then '{}'::jsonb
        else jsonb_build_object('id_rpt_encabezado', v_id_rpt_encabezado)
    end;

    insert into public.doc_venta_propuesta_plantilla (
        codigo,
        descripcion,
        activo,
        contenido_configuracion,
        id_rh_empleado_registro
    ) values (
        'CTEC_PRUEBA',
        'Propuesta tecnica de prueba',
        true,
        v_configuracion,
        v_id_rh_empleado
    )
    on conflict (codigo) do update
       set descripcion = excluded.descripcion,
           activo = true,
           contenido_configuracion = case
               when v_id_rpt_encabezado is null
               then doc_venta_propuesta_plantilla.contenido_configuracion
               else excluded.contenido_configuracion
           end,
           fecha_modificacion = current_timestamp,
           id_rh_empleado_modificacion = v_id_rh_empleado
    returning id into v_id_plantilla;

    insert into public.doc_venta_propuesta_doc_tipo (
        id_doc_tipo,
        activo,
        id_rh_empleado_registro
    ) values (
        v_id_doc_tipo,
        true,
        v_id_rh_empleado
    )
    on conflict (id_doc_tipo) do update
       set activo = true,
           fecha_modificacion = current_timestamp,
           id_rh_empleado_modificacion = v_id_rh_empleado;

    insert into public.doc_venta_propuesta_plantilla_seccion (
        id_doc_venta_propuesta_plantilla,
        codigo,
        titulo,
        orden,
        visible,
        obligatorio,
        contenido_base,
        id_rh_empleado_registro
    ) values
        (
            v_id_plantilla,
            'PRESENTACION',
            'Presentacion',
            10,
            true,
            true,
            jsonb_build_object(
                'formato', 'HTML',
                'version', 1,
                'html', '<p>Por medio de la presente ponemos a su consideracion nuestra propuesta tecnica y comercial.</p>'
            ),
            v_id_rh_empleado
        ),
        (
            v_id_plantilla,
            'ALCANCE',
            'Alcance tecnico',
            20,
            true,
            true,
            jsonb_build_object(
                'formato', 'HTML',
                'version', 1,
                'html', '<p>Describa aqui el alcance, entregables y exclusiones de la propuesta.</p>'
            ),
            v_id_rh_empleado
        ),
        (
            v_id_plantilla,
            'TIEMPO_ENTREGA',
            'Tiempo de entrega',
            30,
            true,
            true,
            jsonb_build_object(
                'formato', 'HTML',
                'version', 1,
                'html', '<p>Indique el plazo estimado y las condiciones para iniciar la entrega.</p>'
            ),
            v_id_rh_empleado
        ),
        (
            v_id_plantilla,
            'GARANTIA',
            'Garantia',
            40,
            true,
            false,
            jsonb_build_object(
                'formato', 'HTML',
                'version', 1,
                'html', '<p>Indique la cobertura y vigencia de la garantia.</p>'
            ),
            v_id_rh_empleado
        ),
        (
            v_id_plantilla,
            'NOTAS',
            'Notas y consideraciones',
            50,
            true,
            false,
            jsonb_build_object(
                'formato', 'HTML',
                'version', 1,
                'html', '<p>Agregue cualquier consideracion adicional aplicable a la propuesta.</p>'
            ),
            v_id_rh_empleado
        )
    on conflict (id_doc_venta_propuesta_plantilla, codigo) do update
       set titulo = excluded.titulo,
           orden = excluded.orden,
           visible = excluded.visible,
           obligatorio = excluded.obligatorio,
           contenido_base = excluded.contenido_base,
           fecha_modificacion = current_timestamp,
           id_rh_empleado_modificacion = v_id_rh_empleado;

    raise notice
        'CTEC: plantilla % creada/actualizada con ID % y tipo de documento %.',
        'CTEC_PRUEBA', v_id_plantilla, v_id_doc_tipo;
end;
$ctec_config$;

-- Verificacion final.
select
    plantilla.id,
    plantilla.codigo,
    plantilla.descripcion,
    plantilla.activo,
    plantilla.contenido_configuracion,
    tipos.tipos_habilitados,
    (
        select count(*)
          from public.doc_venta_propuesta_plantilla_seccion seccion
         where seccion.id_doc_venta_propuesta_plantilla = plantilla.id
    ) as total_secciones
  from public.doc_venta_propuesta_plantilla plantilla
  left join lateral (
      select jsonb_agg(
          jsonb_build_object(
              'id_doc_tipo', tipo.id_doc_tipo,
              'descripcion', doc_tipo.descripcion
          ) order by doc_tipo.descripcion
      ) as tipos_habilitados
        from public.doc_venta_propuesta_doc_tipo tipo
        join public.doc_tipo doc_tipo
          on doc_tipo.id = tipo.id_doc_tipo
       where tipo.activo
  ) tipos on true
 where plantilla.codigo = 'CTEC_PRUEBA';
