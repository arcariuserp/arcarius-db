begin;

create schema if not exists logistica;

alter table public.log_planifica_detalle
    add column if not exists id_doc_venta_detalle bigint;

do $$
begin
    if not exists (
        select 1
          from pg_constraint
         where conname = 'log_planifica_detalle_doc_venta_detalle_fk'
           and conrelid = 'public.log_planifica_detalle'::regclass
    ) then
        alter table public.log_planifica_detalle
            add constraint log_planifica_detalle_doc_venta_detalle_fk
            foreign key (id_doc_venta_detalle)
            references public.doc_venta_detalle(id);
    end if;
end;
$$;

create index if not exists ix_log_planifica_detalle_activo_origen
    on public.log_planifica_detalle(id_log_planifica, id_con_activo)
    where id_con_activo is not null;

create unique index if not exists ux_log_planifica_detalle_venta_origen
    on public.log_planifica_detalle(id_log_planifica, id_doc_venta_detalle)
    where id_doc_venta_detalle is not null;

comment on column public.log_planifica_detalle.id_con_activo is
    'Activo fijo que dio origen a la fotografia de mercancia de Carta Porte.';

comment on column public.log_planifica_detalle.id_doc_venta_detalle is
    'Partida de venta que dio origen a la fotografia de mercancia de Carta Porte.';

create or replace function logistica.buscar_activos_cartaporte(
    p_referencia text default '',
    p_limite integer default 50
)
returns json
language sql
stable
as $$
    select coalesce(json_agg(row_to_json(datos)), '[]'::json)
      from (
        select activo.id,
               activo.codigo,
               coalesce(nullif(activo.nombre, ''), activo.descripcion) as nombre,
               activo.descripcion,
               activo.serie,
               coalesce(activo.unidades, 1) as cantidad,
               coalesce(activo.pesobruto, 0) as peso,
               activo.monto as valor_mercancia,
               activo.id_sat_claveprodservcp,
               clave.codigo as clave_sat,
               activo.id_sat_materialpeligroso,
               activo.id_sat_tipoembalaje,
               (
                   clave.id is not null
                   and case
                       when clave.peligroso = '1' then
                           activo.id_sat_materialpeligroso is not null
                           and activo.id_sat_tipoembalaje is not null
                       when clave.peligroso = '0,1' then
                           (activo.id_sat_materialpeligroso is null and activo.id_sat_tipoembalaje is null)
                           or (activo.id_sat_materialpeligroso is not null and activo.id_sat_tipoembalaje is not null)
                       else
                           activo.id_sat_materialpeligroso is null
                           and activo.id_sat_tipoembalaje is null
                   end
               ) as configuracion_sat_completa
          from public.con_activo activo
          left join public.sat_claveprodservcp clave
            on clave.id = activo.id_sat_claveprodservcp
         where coalesce(activo.flotilla, false) = false
           and (
                coalesce(p_referencia, '') = ''
                or concat_ws(' ', activo.codigo, activo.nombre, activo.descripcion, activo.serie)
                    ilike '%' || p_referencia || '%'
           )
         order by coalesce(nullif(activo.nombre, ''), activo.descripcion), activo.id
         limit greatest(1, least(coalesce(p_limite, 50), 200))
      ) datos;
$$;

comment on function logistica.buscar_activos_cartaporte(text, integer) is
    'Busca activos fijos que pueden utilizarse como origen de mercancias de Carta Porte.';

create or replace function logistica.buscar_documentos_venta_cartaporte(
    p_referencia text default '',
    p_limite integer default 50
)
returns json
language sql
stable
as $$
    select coalesce(json_agg(row_to_json(datos)), '[]'::json)
      from (
        select encabezado.id,
               encabezado.fecha,
               encabezado.folio,
               encabezado.referencia,
               encabezado.id_doc_tipo,
               tipo.descripcion as tipo_documento,
               encabezado.id_cliente,
               concat_ws(' ', cliente.codigo, cliente.nombre, cliente.paterno, cliente.materno) as cliente,
               count(detalle.id) as partidas,
               coalesce(sum(detalle.importe), 0) as importe
          from public.doc_venta_encabezado encabezado
          join public.doc_venta_detalle detalle
            on detalle.id_doc_venta_encabezado = encabezado.id
           and coalesce(detalle.eliminar, false) = false
          join public.cliente cliente on cliente.id = encabezado.id_cliente
          join public.doc_tipo tipo on tipo.id = encabezado.id_doc_tipo
         where (
                coalesce(p_referencia, '') = ''
                or concat_ws(' ', encabezado.id, encabezado.folio, encabezado.referencia,
                             tipo.descripcion, cliente.codigo, cliente.nombre,
                             cliente.paterno, cliente.materno)
                    ilike '%' || p_referencia || '%'
           )
         group by encabezado.id, encabezado.fecha, encabezado.folio,
                  encabezado.referencia, encabezado.id_doc_tipo, tipo.descripcion,
                  encabezado.id_cliente, cliente.codigo, cliente.nombre,
                  cliente.paterno, cliente.materno
         order by encabezado.fecha desc, encabezado.id desc
         limit greatest(1, least(coalesce(p_limite, 50), 200))
      ) datos;
$$;

comment on function logistica.buscar_documentos_venta_cartaporte(text, integer) is
    'Busca remisiones, facturas y otros documentos de venta sin depender de identificadores de tipo hardcodeados.';

create or replace function logistica.previsualizar_documento_venta_cartaporte(
    p_id_doc_venta_encabezado bigint
)
returns json
language sql
stable
as $$
    select json_build_object(
        'encabezado', (
            select row_to_json(datos)
              from (
                select encabezado.id, encabezado.fecha, encabezado.folio,
                       encabezado.referencia, encabezado.id_doc_tipo,
                       tipo.descripcion as tipo_documento,
                       encabezado.id_cliente,
                       concat_ws(' ', cliente.nombre, cliente.paterno, cliente.materno) as cliente
                  from public.doc_venta_encabezado encabezado
                  join public.doc_tipo tipo on tipo.id = encabezado.id_doc_tipo
                  join public.cliente cliente on cliente.id = encabezado.id_cliente
                 where encabezado.id = p_id_doc_venta_encabezado
              ) datos
        ),
        'detalle', coalesce((
            select json_agg(row_to_json(datos) order by datos.id)
              from (
                select detalle.id,
                       detalle.id_inv_producto,
                       coalesce(nullif(detalle.descripcion, ''), producto.descripcion) as descripcion,
                       detalle.cantidad,
                       producto.id_producto_unidad_salida as id_producto_unidad,
                       unidad.descripcion as unidad,
                       coalesce(detalle.id_fin_moneda, encabezado.id_fin_moneda, producto.id_fin_moneda) as id_fin_moneda,
                       producto.id_sat_claveprodserv,
                       producto.id_sat_claveprodservcp,
                       clave.codigo as clave_sat,
                       producto.id_sat_materialpeligroso,
                       producto.id_sat_tipoembalaje,
                       coalesce(producto.peso, 0) as peso_unitario,
                       detalle.cantidad * coalesce(producto.peso, 0) as peso_total,
                       coalesce(detalle.costo, producto.costo, 0) as costo,
                       detalle.precio,
                       (
                           producto.id_producto_unidad_salida is not null
                           and coalesce(detalle.id_fin_moneda, encabezado.id_fin_moneda, producto.id_fin_moneda) is not null
                           and producto.id_sat_claveprodservcp is not null
                           and coalesce(producto.peso, 0) > 0
                       ) as configuracion_completa
                  from public.doc_venta_detalle detalle
                  join public.doc_venta_encabezado encabezado
                    on encabezado.id = detalle.id_doc_venta_encabezado
                  join public.inv_producto producto on producto.id = detalle.id_inv_producto
                  left join public.producto_unidad unidad
                    on unidad.id = producto.id_producto_unidad_salida
                  left join public.sat_claveprodservcp clave
                    on clave.id = producto.id_sat_claveprodservcp
                 where detalle.id_doc_venta_encabezado = p_id_doc_venta_encabezado
                   and coalesce(detalle.eliminar, false) = false
              ) datos
        ), '[]'::json)
    );
$$;

comment on function logistica.previsualizar_documento_venta_cartaporte(bigint) is
    'Previsualiza las partidas y su configuracion SAT antes de importarlas a Carta Porte.';

create or replace function logistica.importar_documento_venta_cartaporte(
    p_id_log_planifica bigint,
    p_id_doc_venta_encabezado bigint
)
returns json
language plpgsql
as $$
declare
    v_invalidas integer;
    v_insertadas integer;
    v_existentes integer;
    v_documento_actual bigint;
begin
    select id_doc_venta_encabezado
      into v_documento_actual
      from public.log_planifica
     where id = p_id_log_planifica
     for update;

    if not found then
        raise exception 'La Carta Porte % no existe.', p_id_log_planifica;
    end if;

    if not exists (
        select 1 from public.doc_venta_encabezado
         where id = p_id_doc_venta_encabezado
    ) then
        raise exception 'El documento de venta % no existe.', p_id_doc_venta_encabezado;
    end if;

    if v_documento_actual is not null
       and v_documento_actual <> p_id_doc_venta_encabezado then
        raise exception 'La Carta Porte ya esta vinculada al documento de venta %.', v_documento_actual;
    end if;

    select count(*)
      into v_invalidas
      from public.doc_venta_detalle detalle
      join public.doc_venta_encabezado encabezado on encabezado.id = detalle.id_doc_venta_encabezado
      join public.inv_producto producto on producto.id = detalle.id_inv_producto
     where detalle.id_doc_venta_encabezado = p_id_doc_venta_encabezado
       and coalesce(detalle.eliminar, false) = false
       and (
            producto.id_producto_unidad_salida is null
            or coalesce(detalle.id_fin_moneda, encabezado.id_fin_moneda, producto.id_fin_moneda) is null
            or producto.id_sat_claveprodservcp is null
            or coalesce(producto.peso, 0) <= 0
       );

    if v_invalidas > 0 then
        raise exception 'Existen % partidas sin unidad, moneda, clave SAT Carta Porte o peso.', v_invalidas;
    end if;

    select count(*)
      into v_existentes
      from public.log_planifica_detalle destino
      join public.doc_venta_detalle origen on origen.id = destino.id_doc_venta_detalle
     where destino.id_log_planifica = p_id_log_planifica
       and origen.id_doc_venta_encabezado = p_id_doc_venta_encabezado;

    insert into public.log_planifica_detalle (
        id_log_planifica, id_producto_unidad, id_fin_moneda, id_proveedor,
        cantidad, descripcion, valumen, peso, temperatura, referencia,
        costo, precio, id_sat_claveprodserv, id_sat_claveprodservcp,
        id_sat_materialpeligroso, id_sat_tipoembalaje,
        id_sat_fraccionarancelaria, id_inv_producto, id_doc_venta_detalle
    )
    select p_id_log_planifica,
           producto.id_producto_unidad_salida,
           coalesce(detalle.id_fin_moneda, encabezado.id_fin_moneda, producto.id_fin_moneda),
           producto.id_proveedor,
           detalle.cantidad,
           coalesce(nullif(detalle.descripcion, ''), producto.descripcion),
           producto.volumen * detalle.cantidad,
           producto.peso * detalle.cantidad,
           0,
           coalesce(detalle.codigo, ''),
           coalesce(detalle.costo, producto.costo, 0),
           detalle.precio,
           producto.id_sat_claveprodserv,
           producto.id_sat_claveprodservcp,
           producto.id_sat_materialpeligroso,
           producto.id_sat_tipoembalaje,
           producto.id_sat_fraccionarancelaria,
           producto.id,
           detalle.id
      from public.doc_venta_detalle detalle
      join public.doc_venta_encabezado encabezado on encabezado.id = detalle.id_doc_venta_encabezado
      join public.inv_producto producto on producto.id = detalle.id_inv_producto
     where detalle.id_doc_venta_encabezado = p_id_doc_venta_encabezado
       and coalesce(detalle.eliminar, false) = false
       and not exists (
            select 1
              from public.log_planifica_detalle existente
             where existente.id_log_planifica = p_id_log_planifica
               and existente.id_doc_venta_detalle = detalle.id
       );

    get diagnostics v_insertadas = row_count;

    update public.log_planifica
       set id_doc_venta_encabezado = p_id_doc_venta_encabezado
     where id = p_id_log_planifica;

    return json_build_object(
        'id_log_planifica', p_id_log_planifica,
        'id_doc_venta_encabezado', p_id_doc_venta_encabezado,
        'insertadas', v_insertadas,
        'existentes', v_existentes
    );
end;
$$;

comment on function logistica.importar_documento_venta_cartaporte(bigint, bigint) is
    'Copia atomicamente las partidas de una venta como fotografia de mercancias e impide duplicarlas.';

create or replace function logistica.importar_activos_cartaporte(
    p_id_log_planifica bigint,
    p_activos jsonb
)
returns json
language plpgsql
as $$
declare
    v_invalidos integer;
    v_insertadas integer;
    v_existentes integer;
begin
    perform 1
      from public.log_planifica
     where id = p_id_log_planifica
     for update;

    if not found then
        raise exception 'La Carta Porte % no existe.', p_id_log_planifica;
    end if;

    if p_activos is null or jsonb_typeof(p_activos) <> 'array' or jsonb_array_length(p_activos) = 0 then
        raise exception 'Debe seleccionar al menos un activo.';
    end if;

    with seleccion as (
        select distinct
               nullif(elemento ->> 'id_con_activo', '')::bigint as id_con_activo,
               nullif(elemento ->> 'id_producto_unidad', '')::bigint as id_producto_unidad,
               nullif(elemento ->> 'id_fin_moneda', '')::bigint as id_fin_moneda,
               coalesce(nullif(elemento ->> 'cantidad', '')::numeric, activo.unidades, 1) as cantidad,
               coalesce(nullif(elemento ->> 'peso', '')::numeric, activo.pesobruto, 0) as peso
          from jsonb_array_elements(p_activos) elemento
          left join public.con_activo activo
            on activo.id = nullif(elemento ->> 'id_con_activo', '')::bigint
    )
    select count(*)
      into v_invalidos
      from seleccion
      left join public.con_activo activo on activo.id = seleccion.id_con_activo
      left join public.sat_claveprodservcp clave on clave.id = activo.id_sat_claveprodservcp
     where activo.id is null
        or clave.id is null
        or case
               when clave.peligroso = '1' then
                   activo.id_sat_materialpeligroso is null
                   or activo.id_sat_tipoembalaje is null
               when clave.peligroso = '0,1' then
                   (activo.id_sat_materialpeligroso is null) <> (activo.id_sat_tipoembalaje is null)
               else
                   activo.id_sat_materialpeligroso is not null
                   or activo.id_sat_tipoembalaje is not null
           end
        or seleccion.id_producto_unidad is null
        or seleccion.id_fin_moneda is null
        or seleccion.cantidad <= 0
        or seleccion.peso <= 0;

    if v_invalidos > 0 then
        raise exception 'Existen % activos sin unidad, moneda, configuración SAT Carta Porte, cantidad o peso.', v_invalidos;
    end if;

    select count(*)
      into v_existentes
      from public.log_planifica_detalle detalle
     where detalle.id_log_planifica = p_id_log_planifica
       and detalle.id_con_activo in (
            select nullif(elemento ->> 'id_con_activo', '')::bigint
              from jsonb_array_elements(p_activos) elemento
       );

    with seleccion as (
        select distinct on (activo.id)
               activo.*,
               nullif(elemento ->> 'id_producto_unidad', '')::bigint as unidad_carta_porte,
               nullif(elemento ->> 'id_fin_moneda', '')::bigint as moneda_carta_porte,
               coalesce(nullif(elemento ->> 'cantidad', '')::numeric, activo.unidades, 1) as cantidad_carta_porte,
               coalesce(nullif(elemento ->> 'peso', '')::numeric, activo.pesobruto, 0) as peso_carta_porte
          from jsonb_array_elements(p_activos) elemento
          join public.con_activo activo
            on activo.id = nullif(elemento ->> 'id_con_activo', '')::bigint
         order by activo.id
    )
    insert into public.log_planifica_detalle (
        id_log_planifica, id_producto_unidad, id_fin_moneda,
        cantidad, descripcion, valumen, peso, temperatura, referencia,
        costo, precio, id_sat_claveprodservcp, id_sat_materialpeligroso,
        id_sat_tipoembalaje, id_con_activo
    )
    select p_id_log_planifica,
           seleccion.unidad_carta_porte,
           seleccion.moneda_carta_porte,
           seleccion.cantidad_carta_porte,
           seleccion.descripcion,
           0,
           seleccion.peso_carta_porte,
           0,
           coalesce(seleccion.codigo, seleccion.serie, ''),
           seleccion.monto,
           0,
           seleccion.id_sat_claveprodservcp,
           seleccion.id_sat_materialpeligroso,
           seleccion.id_sat_tipoembalaje,
           seleccion.id
      from seleccion
     where not exists (
            select 1
              from public.log_planifica_detalle existente
             where existente.id_log_planifica = p_id_log_planifica
               and existente.id_con_activo = seleccion.id
       );

    get diagnostics v_insertadas = row_count;

    return json_build_object(
        'id_log_planifica', p_id_log_planifica,
        'insertadas', v_insertadas,
        'existentes', v_existentes
    );
end;
$$;

comment on function logistica.importar_activos_cartaporte(bigint, jsonb) is
    'Copia activos seleccionados como fotografias de mercancia e impide duplicarlos dentro de una Carta Porte.';

commit;
