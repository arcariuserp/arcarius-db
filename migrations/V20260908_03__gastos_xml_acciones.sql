-- Requiere V20260908_01 y V20260908_02. PostgreSQL 13+.
begin;
set local lock_timeout = '10s';

-- Usa la asignacion de seguridad del menu desktop, sin conceder permisos nuevos.
create or replace function contabilidad.gasto_permiso_modificar(p_usuario bigint)
returns boolean language sql stable as $$
    with recursive opciones as (
        select m.id, m.nombre from public.menu m
        where m.id_cfg_forma in (select id from public.cfg_forma where descripcion = 'xook.sia.contabilidad.frmGastos')
        union
        select m.id, m.nombre from public.menu m join opciones padre on m.id_padre = padre.id
    )
    select exists(select 1 from opciones m join public.menu_empleado e on e.id_menu = m.id
        where m.nombre = 'itemModificar' and e.id_empleado = p_usuario and e.acceso and e.ejecuta);
$$;

-- Devuelve metadatos reconocidos sin crear proveedores ni seleccionar coincidencias ambiguas.
create or replace function contabilidad.gasto_xml_preparar(p_usuario bigint, p_gasto bigint, p_dato jsonb)
returns jsonb language plpgsql stable as $$
declare v_rfc text; v_proveedor bigint; v_moneda bigint; v_categoria bigint; v_moneda_gasto bigint;
begin
    if not contabilidad.gasto_acceso(p_usuario, p_gasto) then
        raise exception 'No tiene acceso al gasto.' using errcode = '42501';
    end if;
    select upper(trim(e.rfc)), g.id_fin_moneda into v_rfc, v_moneda_gasto from public.con_gasto_encabezado g
    join public.conf_empresa e on e.id = g.id_conf_empresa where g.id = p_gasto;
    if v_rfc is null or v_rfc <> p_dato->>'receptor_rfc' then
        raise exception 'El RFC receptor del XML no corresponde a la empresa del gasto.' using errcode = '23514';
    end if;
    select case when count(*) = 1 then min(id) end into v_proveedor
    from public.proveedor where upper(trim(rfc)) = p_dato->>'emisor_rfc';
    select case when count(*) = 1 then min(id) end into v_moneda
    from public.fin_moneda where upper(trim(simbolo2)) = p_dato->>'moneda' and activa;
    if v_moneda is null then raise exception 'La moneda del XML no tiene una coincidencia activa y unica en el catalogo.' using errcode = '23514'; end if;
    -- El trigger _tr_con_gasto_detalle_valida impone la moneda del encabezado.
    if v_moneda_gasto is distinct from v_moneda then
        raise exception 'La moneda del XML debe coincidir con la del gasto. Capture este comprobante en un gasto de su misma moneda.' using errcode = '23514';
    end if;
    if (p_dato->>'total')::numeric <> trunc((p_dato->>'total')::numeric, 2) then
        raise exception 'La funcion contable admite importes con hasta dos decimales; el total del XML requiere mas precision.' using errcode = '23514';
    end if;
    select case when count(distinct id_con_gasto_catalogo) = 1 then min(id_con_gasto_catalogo) end into v_categoria
    from public.proveedor_con_gasto_catalogo where id_proveedor = v_proveedor;
    if exists(select 1 from public.con_gasto_detalle d join public.con_gasto_encabezado g on g.id = d.id_con_gasto_encabezado
        where upper(trim(d.uuid)) = p_dato->>'uuid' and g.id_doc_estatus <> 3)
        or exists(select 1 from public.doc_compra_encabezado where upper(trim(uuid)) = p_dato->>'uuid' and id_doc_estatus <> 3) then
        raise exception 'El UUID ya esta registrado en un gasto o compra no cancelado.' using errcode = '23514';
    end if;
    return p_dato || jsonb_build_object('id_proveedor', v_proveedor, 'id_fin_moneda', v_moneda,
                                      'id_con_gasto_catalogo', v_categoria);
end;
$$;
-- Mantiene el mismo punto de entrada de alta que utiliza clsImportaComprobantes.
-- La comprobacion final revierte TODO si los triggers del cliente no concilian.
create or replace function contabilidad.gasto_xml_guardar(p_usuario bigint, p_gasto bigint, p_proveedor bigint,
    p_categoria bigint, p_centro bigint, p_administrativo boolean, p_dato jsonb, p_archivo bytea, p_nombre text)
returns jsonb language plpgsql volatile as $$
declare v_estatus bigint; v_previo jsonb; v_partida bigint; v_impuesto bigint; v_tax jsonb;
    v_moneda bigint; v_metodo bigint; v_forma bigint; v_uso bigint; v_total numeric; v_base numeric;
    v_consecutivo bigint; v_moneda_guardada bigint;
begin
    select id_doc_estatus into v_estatus from public.con_gasto_encabezado where id = p_gasto for update;
    if not contabilidad.gasto_acceso(p_usuario, p_gasto)
       or (p_administrativo and not contabilidad.gasto_permiso_modificar(p_usuario))
       or not (contabilidad.gasto_modo_edicion(v_estatus) or (p_administrativo and contabilidad.gasto_permiso_modificar(p_usuario))) then
        raise exception 'No tiene permiso para importar al gasto en su estatus actual.' using errcode = '42501';
    end if;
    if p_archivo is null or octet_length(p_archivo) = 0 or octet_length(p_archivo) > 5242880 then
        raise exception 'El archivo XML esta vacio o supera 5 MB.' using errcode = '23514';
    end if;
    perform pg_advisory_xact_lock(hashtextextended(p_dato->>'uuid', 0));
    v_previo := contabilidad.gasto_xml_preparar(p_usuario, p_gasto, p_dato);
    if not exists(select 1 from public.proveedor where id = p_proveedor and upper(trim(rfc)) = p_dato->>'emisor_rfc') then
        raise exception 'Seleccione el proveedor que corresponde al RFC emisor del XML.' using errcode = '23514';
    end if;
    if not exists(select 1 from public.con_gasto_catalogo where id = p_categoria) then
        raise exception 'Seleccione una categoria de gasto valida.' using errcode = '23514';
    end if;
    if p_centro > 0 and not exists(select 1 from public.rh_empleado_cc_catalogo where id_rh_empleado = p_usuario and id_cc_lista = p_centro) then
        raise exception 'El centro de costos no esta asignado al usuario.' using errcode = '42501';
    end if;
    v_moneda := (v_previo->>'id_fin_moneda')::bigint;
    select case when count(*) = 1 then min(id) end into v_metodo from public.doc_venta_metodopago where codigo = p_dato->>'metodo';
    select case when count(*) = 1 then min(id) end into v_forma from public.doc_cobro_sat where codigo = p_dato->>'forma';
    select case when count(*) = 1 then min(id) end into v_uso from public.sat_usocfdi where codigo = p_dato->>'uso';
    if v_metodo is null or v_forma is null or v_uso is null then
        raise exception 'Revise los catalogos de metodo, forma de pago y uso CFDI del XML.' using errcode = '23514';
    end if;
    -- La funcion real toma el ID de consecutivos(53), no de una secuencia.
    -- Serializar las importaciones antes de leer ese ID; no corregir contadores a ciegas.
    select consecutivo into v_consecutivo from public.consecutivos where id = 53 for update;
    if v_consecutivo is null or v_consecutivo <= 0 then
        raise exception 'Falta configurar el consecutivo 53 para las partidas de gasto.' using errcode = '23514';
    end if;
    if exists(select 1 from public.con_gasto_detalle where id = v_consecutivo) then
        raise exception 'El consecutivo 53 apunta a una partida existente (%). Revise su sincronizacion con la secuencia de captura manual.', v_consecutivo using errcode = '23514';
    end if;
    -- Firma confirmada: varchar, varchar, numeric, bigint, bigint, date, bigint, numeric.
    -- importe = total a pagar; baseimpuesto = subtotal menos descuento.
    -- La funcion no agrega impuestos ni recalcula el total al insertarlos.
    v_partida := public.sp_con_gasto_detalle_insert((p_dato->>'concepto')::varchar, (p_dato->>'referencia')::varchar,
        (p_dato->>'total')::numeric, p_categoria, p_gasto, (p_dato->>'fecha')::date, p_proveedor,
        (p_dato->>'base')::numeric);
    if v_partida is null or v_partida <= 0 then raise exception 'La funcion de alta no devolvio la partida.' using errcode = '23514'; end if;
    -- Nunca duplicar impuestos que una personalizacion haya agregado al dar de alta.
    if exists(select 1 from public.con_gasto_detalle_impuesto where id_con_gasto_detalle = v_partida) then
        raise exception 'La funcion de alta genero impuestos automaticamente. Revise su definicion antes de importar XML.' using errcode = '23514';
    end if;
    update public.con_gasto_detalle set uuid = p_dato->>'uuid', id_fin_moneda = v_moneda,
        tc = (p_dato->>'tc')::numeric, id_doc_venta_metodopago = v_metodo,
        id_doc_cobro_sat = v_forma, id_sat_usocfdi = v_uso, id_cc_lista = case when p_centro > 0 then p_centro end
    where id = v_partida and id_con_gasto_encabezado = p_gasto;
    if not found then raise exception 'La funcion de alta no devolvio una partida del gasto indicado.' using errcode = '23514'; end if;
    for v_tax in select value from jsonb_array_elements(p_dato->'impuestos') loop
        select case when count(distinct i.id) = 1 then min(i.id) end into v_impuesto
        from public.doc_impuesto i
        where i.id in(select id_doc_impuesto from public.con_gasto_impuesto where id_con_gasto_catalogo = p_categoria)
          and i.retencion = (v_tax->>'retencion')::boolean
          and i.tasa = (v_tax->>'tasa')::numeric
          and i.id_doc_impuesto_factor = case v_tax->>'factor' when 'Tasa' then 1 when 'Cuota' then 2 when 'Exento' then 3 end
          and upper(trim(i.descripcion_sat)) = case when (v_tax->>'local')::boolean then upper(v_tax->>'codigo')
              else (select upper(trim(descripcion)) from public.doc_impuesto_tipo where codigo = v_tax->>'codigo') end;
        if v_impuesto is null then
            raise exception 'No hay una coincidencia unica de impuesto % / % / tasa % en la categoria seleccionada.',
                v_tax->>'codigo', v_tax->>'factor', v_tax->>'tasa' using errcode = '23514';
        end if;
        insert into public.con_gasto_detalle_impuesto(id_doc_impuesto, id_con_gasto_detalle, importe, base)
        values(v_impuesto, v_partida, (v_tax->>'importe')::numeric, (v_tax->>'base')::numeric);
    end loop;
    -- Verificar los valores realmente persistidos despues de todos los triggers.
    select importe, baseimpuesto, id_fin_moneda into v_total, v_base, v_moneda_guardada from public.con_gasto_detalle where id = v_partida;
    if v_total is distinct from (p_dato->>'total')::numeric
       or v_base is distinct from (p_dato->>'base')::numeric
       or v_moneda_guardada is distinct from v_moneda then
        raise exception 'Los calculos contables de la partida no concilian con el XML. Revise sp_con_gasto_detalle_insert y sus triggers; no se guardo el comprobante.' using errcode = '23514';
    end if;
    insert into public.con_gasto_detalle_archivo(nombre, archivo, id_con_gasto_detalle)
    values(p_nombre, p_archivo, v_partida);
    update public.fis_registro_xml set marca = true where upper(trim(uuid)) = p_dato->>'uuid';
    return jsonb_build_object('id', v_partida::text, 'uuid', p_dato->>'uuid', 'importe', v_total);
end;
$$;
commit;
