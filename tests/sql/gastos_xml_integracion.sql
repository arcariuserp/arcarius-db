-- Ejecutar completo en una BASE DE PRUEBA, despues de V20260908_03 corregida y V20260908_04.
-- Prueba la persistencia SQL; el lector XML se prueba por separado en Java.
-- Revierte filas y consecutivo 53; las secuencias de adjuntos/impuestos pueden dejar huecos.
begin;
set local lock_timeout = '5s';
set local statement_timeout = '60s';
do $$
declare
    v record; v_dato jsonb; v_respuesta jsonb; v_id bigint; v_otra_moneda text;
    v_uuid text := upper(md5(random()::text || clock_timestamp()::text)::uuid::text);
    v_contador bigint; v_cantidad bigint; v_fallo jsonb;
    v_xml text; v_clave text; v_otro_xml text; v_otro_dato jsonb; v_version integer; v_lector text;
begin
    -- Detectar una migracion omitida o revertida ANTES de insertar el primer archivo.
    select pg_get_functiondef(to_regprocedure('public.stp_con_gasto_partida(bigint)')) into v_lector;
    if v_lector is null or position('http://www.sat.gob.mx/cfd/4' in v_lector) = 0
       or position('v_namespaces' in v_lector) = 0 or position('split_part' in v_lector) > 0 then
        raise exception 'Esta base todavia no tiene el lector XML de V04.'
            using hint = 'Ejecute ROLLBACK en esta conexion, aplique V20260908_04__gastos_xml_lectura_adjunto.sql completo y vuelva a ejecutar este archivo actualizado.';
    end if;
    if to_regprocedure('public.sp_con_gasto_detalle_insert(character varying,character varying,numeric,bigint,bigint,date,bigint,numeric)') is null then
        raise exception 'Falta la firma de ocho argumentos de sp_con_gasto_detalle_insert.';
    end if;
    if not exists(select 1 from pg_trigger where tgrelid = 'public.con_gasto_detalle_archivo'::regclass
        and tgname = 'tr_con_gasto_detalle_archivo_inserta' and tgenabled in ('O', 'A')) then
        raise exception 'Falta el trigger activo de lectura del adjunto XML.';
    end if;
    select codigo into v_clave from public.sat_claveprodserv order by id limit 1;
    if v_clave is null then raise exception 'Falta una clave de producto/servicio SAT para la prueba.'; end if;
    -- Reutiliza referencias existentes sin crear ni modificar catalogos.
    select permisos.id_rh_empleado as usuario, g.id as gasto, p.id as proveedor,
           d.id_con_gasto_catalogo as categoria, upper(trim(e.rfc)) as receptor,
           upper(trim(p.rfc)) as emisor, upper(trim(m.simbolo2)) as moneda,
           i.id as impuesto, tipo.codigo as codigo_impuesto, i.tasa
    into v
    from public.con_gasto_encabezado g
    join public.rh_empleado_doc_estatus_visible permisos on permisos.id_doc_tipo = 1001 and permisos.id_doc_estatus = g.id_doc_estatus
    join public.conf_empresa e on e.id = g.id_conf_empresa
    join public.fin_moneda m on m.id = g.id_fin_moneda and m.activa
    join public.con_gasto_detalle d on d.id_con_gasto_encabezado = g.id
    join public.proveedor p on p.id = d.id_proveedor
    join public.con_gasto_impuesto gi on gi.id_con_gasto_catalogo = d.id_con_gasto_catalogo
    join public.doc_impuesto i on i.id = gi.id_doc_impuesto
    join public.doc_impuesto_tipo tipo on upper(trim(tipo.descripcion)) = upper(trim(i.descripcion_sat))
    where g.id_doc_estatus = 1 and coalesce(p.compragasto, 1) <> 2
      and length(trim(e.rfc)) > 0 and length(trim(p.rfc)) > 0 and length(trim(m.simbolo2)) > 0
      and not i.retencion and i.id_doc_impuesto_factor = 1 and i.tasa between 0 and 100
      and i.tasa = round(i.tasa, 2)
      and i.id_doc_impuesto_tipo = tipo.id and i.tipo in (2,3) and i.descripcion not ilike '%NO DEDUCIBLE%'
      and round(i.tasa_sat, 1) = round(i.tasa / 100, 3) * 100
      and (select count(*) from public.doc_impuesto otro
           where otro.id_doc_impuesto_tipo = tipo.id and otro.id_doc_impuesto_factor = 1
             and otro.tipo in (2,3) and not otro.retencion and otro.descripcion not ilike '%NO DEDUCIBLE%'
             and round(otro.tasa_sat, 1) = round(i.tasa / 100, 3) * 100) = 1
    limit 1;
    if v.gasto is null then
        raise exception 'Prepare un gasto en EDICION, visible para un empleado, con una partida/proveedor apto y una categoria que tenga un impuesto de traslado tipo Tasa.';
    end if;
    raise notice 'Prueba con gasto %, empleado %, proveedor %, categoria %', v.gasto, v.usuario, v.proveedor, v.categoria;
    perform 1 from public.con_gasto_encabezado where id = v.gasto for update;
    select consecutivo into v_contador from public.consecutivos where id = 53 for update;
    if v_contador is null or v_contador <= 0 or exists(select 1 from public.con_gasto_detalle where id = v_contador) then
        raise exception 'Revise primero el consecutivo 53 con gastos_secuencias_diagnostico.sql; esta prueba no lo repara automaticamente.';
    end if;
    v_dato := jsonb_build_object('uuid', v_uuid, 'emisor_rfc', v.emisor, 'receptor_rfc', v.receptor,
        'moneda', v.moneda, 'tc', 1, 'concepto', 'Prueba temporal de importacion', 'referencia', 'PRUEBA-ROLLBACK',
        'fecha', current_date::text, 'total', 100 + v.tasa, 'base', 100, 'metodo', 'PUE', 'forma', '03', 'uso', 'G03',
        'impuestos', jsonb_build_array(jsonb_build_object('codigo', v.codigo_impuesto, 'factor', 'Tasa',
            'tasa', v.tasa, 'retencion', false, 'local', false, 'base', 100, 'importe', v.tasa)));
    -- Documento CFDI sintetico con conceptos e impuestos: el trigger SI lo procesa.
    -- XMLATTRIBUTES escapa los valores de catalogos; no se interpolan como XML crudo.
    v_xml := xmlelement(name "c:Comprobante", xmlattributes(
        'http://www.sat.gob.mx/cfd/4' as "xmlns:c", 'http://www.sat.gob.mx/TimbreFiscalDigital' as "xmlns:t",
        '4.0' as "Version", 'I' as "TipoDeComprobante", current_date::text || 'T12:00:00' as "Fecha",
        100 as "SubTotal", 100 + v.tasa as "Total", v.moneda as "Moneda", 1 as "TipoCambio", 'PUE' as "MetodoPago", '03' as "FormaPago"),
        xmlelement(name "c:Emisor", xmlattributes(v.emisor as "Rfc", 'Proveedor de prueba' as "Nombre")),
        xmlelement(name "c:Receptor", xmlattributes(v.receptor as "Rfc", 'G03' as "UsoCFDI")),
        xmlelement(name "c:Conceptos",
            xmlelement(name "c:Concepto", xmlattributes(v_clave as "ClaveProdServ", 1 as "Cantidad", 'E48' as "ClaveUnidad",
                100 as "ValorUnitario", 0 as "Descuento", 100 as "Importe", 'Prueba temporal de importacion' as "Descripcion"),
                xmlelement(name "c:Impuestos", xmlelement(name "c:Traslados",
                    xmlelement(name "c:Traslado", xmlattributes(v.codigo_impuesto as "Impuesto", 'Tasa' as "TipoFactor",
                        v.tasa / 100 as "TasaOCuota", 100 as "Base", v.tasa as "Importe")))))),
        xmlelement(name "c:Complemento", xmlelement(name "t:TimbreFiscalDigital", xmlattributes(v_uuid as "UUID")))
    )::text;
    -- El impuesto invalido falla DESPUES del alta: verificar rollback de fila y contador.
    select count(*) into v_cantidad from public.con_gasto_detalle where id_con_gasto_encabezado = v.gasto;
    v_fallo := jsonb_set(v_dato, '{impuestos,0,codigo}', '"__IMPUESTO_INEXISTENTE__"'::jsonb);
    begin
        perform contabilidad.gasto_xml_guardar(v.usuario, v.gasto, v.proveedor, v.categoria, -1, false,
            v_fallo, convert_to(v_xml, 'UTF8'), 'prueba.xml');
        raise exception 'Se permitio un impuesto no configurado.';
    exception when check_violation then null;
    end;
    if (select count(*) from public.con_gasto_detalle where id_con_gasto_encabezado = v.gasto) <> v_cantidad
       or (select consecutivo from public.consecutivos where id = 53) <> v_contador then
        raise exception 'El fallo no revirtio la partida o el consecutivo.';
    end if;
    -- Provocar un fallo REAL dentro del trigger del adjunto y comprobar rollback.
    begin
        perform contabilidad.gasto_xml_guardar(v.usuario, v.gasto, v.proveedor, v.categoria, -1, false,
            v_dato, convert_to('<prueba/>', 'UTF8'), 'invalido.xml');
        raise exception 'El trigger acepto un documento que no es CFDI.';
    exception when sqlstate 'E0002' then null;
    end;
    if (select count(*) from public.con_gasto_detalle where id_con_gasto_encabezado = v.gasto) <> v_cantidad
       or (select consecutivo from public.consecutivos where id = 53) <> v_contador then
        raise exception 'El fallo del adjunto no revirtio la partida o el consecutivo.';
    end if;
    v_respuesta := contabilidad.gasto_xml_guardar(v.usuario, v.gasto, v.proveedor, v.categoria, -1, false,
        v_dato, convert_to(v_xml, 'UTF8'), 'prueba.xml');
    v_id := (v_respuesta->>'id')::bigint;
    if not exists(select 1 from public.con_gasto_detalle where id = v_id and importe = 100 + v.tasa and baseimpuesto = 100)
       or (select count(*) from public.con_gasto_detalle_impuesto where id_con_gasto_detalle = v_id) <> 1
       or not exists(select 1 from public.con_gasto_detalle_archivo where id_con_gasto_detalle = v_id and archivo = convert_to(v_xml, 'UTF8')) then
        raise exception 'Partida, total, base, impuestos o archivo incorrectos.';
    end if;
    if (select count(*) from public.con_gasto_partida where id_con_gasto_detalle = v_id) <> 1
       or not exists(select 1 from public.con_gasto_partida p join public.con_gasto_partida_impuesto i on i.id_con_gasto_partida = p.id
            where p.id_con_gasto_detalle = v_id and i.id_doc_impuesto = v.impuesto and i.base = 100 and i.importe = v.tasa) then
        raise exception 'El trigger no genero el concepto SAT y su impuesto.';
    end if;
    if (select consecutivo from public.consecutivos where id = 53) <> v_contador + 1 then
        raise exception 'El consecutivo no avanzo exactamente una vez.';
    end if;
    begin
        perform contabilidad.gasto_xml_guardar(v.usuario, v.gasto, v.proveedor, v.categoria, -1, false,
            v_dato, convert_to(v_xml, 'UTF8'), 'duplicado.xml');
        raise exception 'Se permitio repetir el UUID.';
    exception when check_violation then null;
    end;
    select upper(trim(simbolo2)) into v_otra_moneda from public.fin_moneda where activa and upper(trim(simbolo2)) <> v.moneda limit 1;
    if v_otra_moneda is not null then
        begin
            perform contabilidad.gasto_xml_preparar(v.usuario, v.gasto, jsonb_set(v_dato, '{moneda}', to_jsonb(v_otra_moneda)));
            raise exception 'Se permitio un XML de otra moneda.';
        exception when check_violation then null;
        end;
    end if;
    -- Repetir con CFDI 3.3 y con el prefijo tradicional cfdi en CFDI 4.0.
    for v_version in 1..2 loop
        v_otro_dato := jsonb_set(v_dato, '{uuid}', to_jsonb(upper(md5(random()::text || clock_timestamp()::text)::uuid::text)));
        v_otro_xml := replace(v_xml, v_uuid, v_otro_dato->>'uuid');
        if v_version = 1 then
            v_otro_xml := replace(replace(v_otro_xml, '/cfd/4', '/cfd/3'), 'Version="4.0"', 'Version="3.3"');
        else
            v_otro_xml := replace(replace(v_otro_xml, 'c:', 'cfdi:'), 'xmlns:c=', 'xmlns:cfdi=');
        end if;
        v_respuesta := contabilidad.gasto_xml_guardar(v.usuario, v.gasto, v.proveedor, v.categoria, -1, false,
            v_otro_dato, convert_to(v_otro_xml, 'UTF8'), 'variante.xml');
        if (select count(*) from public.con_gasto_partida where id_con_gasto_detalle = (v_respuesta->>'id')::bigint) <> 1 then
            raise exception 'El trigger omitio el concepto de la variante %.', v_version;
        end if;
    end loop;
    raise notice 'OK: firma de ocho argumentos, total/base, impuestos, conceptos SAT, CFDI 3.3/4.0, prefijos, rollback del adjunto, consecutivo y duplicidad. ROLLBACK final.';
end;
$$;
rollback;
