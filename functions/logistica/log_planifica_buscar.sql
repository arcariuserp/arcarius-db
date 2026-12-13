create or replace function logistica.log_planifica_buscar(
    _id_empleado bigint,
    _id_doc_estatus bigint,
    _fecha_inicial date,
    _fecha_final date
) returns jsonb
    language plpgsql
as $$
declare
    DataSource json;
    Columns json;
begin
    -- 2021-12-07: Elizandro Casillas. Listado de cartas porte.
    -- 2026-09-08: Poliza, aseguradora, vencimiento y vigencia del vehiculo.
    -- Revision informativa actual; no sustituye la validacion final del PAC.
    -- Reutiliza logistica.validar_cartaporte_timbrado(bigint).
    -- _id_empleado se conserva por compatibilidad; la definicion original no lo filtra.
    DataSource := (
        select array_to_json(array_agg(row_to_json(datos)))
        from (
            select
                log_planifica.id,
                coalesce(cliente.nombre || ' ' || cliente.paterno || ' ' || cliente.paterno,
                    log_planifica.destinatario_nombre) nombre,
                coalesce(log_planifica_sat.uuid, '') uuid,
                doc_tipo.prefijo || lpad(coalesce(log_planifica.folio, 0)::varchar, 7, '0')::varchar folio,
                doc_estatus.descripcion estatus,
                doc_estatus.color estatus_color,
                public._fn_color_contraste(doc_estatus.color) texto_color,
                log_planifica.fecha::date fecha,
                log_planifica.fecha_inicial::date fecha_inicial,
                log_planifica.fecha_final::date fecha_final,
                to_char(log_planifica.hora_inicial, 'HH24:MI:SS') hora_inicial,
                to_char(log_planifica.hora_final, 'HH24:MI:SS') hora_final,
                poliza.numero seguro_numero,
                aseguradora.descripcion seguro_aseguradora,
                poliza.fecha_final::date seguro_fecha_final,
                case
                    when poliza.id is null then 'SinSeguro'
                    when poliza.fecha_inicial is null or poliza.fecha_final is null
                        or poliza.fecha_final < poliza.fecha_inicial then 'SinFecha'
                    when poliza.fecha_final < current_date then 'Vencido'
                    when poliza.fecha_inicial > current_date then 'NoIniciado'
                    when poliza.fecha_final <= current_date + 30 then 'PorVencer'
                    else 'Vigente'
                end seguro_vigencia,
                con_activo.descripcion as transporte,
                con_activo.matricula as transporte_placas,
                nullif(trim(concat_ws(' ', operador.nombre, operador.paterno, operador.materno)), '') as operador,
                operador.rfc as operador_rfc,
                operador.licencia as operador_licencia,
                log_planifica.remitente_nombre as origen,
                log_planifica.destinatario_nombre as destino,
                log_planifica.remitente_codigopostal as origen_cp,
                log_planifica.destinatario_codigopostal as destino_cp,
                mercancias.total as mercancias_partidas,
                mercancias.peso as mercancias_peso_kg,
                mercancias.peligrosas as mercancias_peligrosas,
                coalesce(log_planifica.internacional, false) as internacional,
                now() as validacion_fecha,
                jsonb_array_length(revision.errores) as validacion_pendientes,
                jsonb_array_length(avisos.data) as validacion_avisos,
                case when jsonb_array_length(revision.errores) > 0 then 'Pendientes'
                     when jsonb_array_length(avisos.data) > 0 then 'Avisos'
                     else 'SinPendientes' end as validacion_estado,
                revision.errores as validacion_errores,
                avisos.data as validacion_advertencias
            from public.log_planifica
                left join public.cliente_domicilio on cliente_domicilio.id = log_planifica.id_cliente_domicilio
                left join public.cliente on cliente.id = cliente_domicilio.id_cliente
                left join public.con_activo on con_activo.id = log_planifica.id_con_activo
                left join public.log_planifica_sat on log_planifica_sat.id_log_planifica = log_planifica.id
                left join public.rh_empleado operador on operador.id = log_planifica.id_rh_empleado
                left join public.sat_figuratransporte figura on figura.id = log_planifica.id_sat_figuratransporte
                left join public.sat_configautotransporte configuracion on configuracion.id = con_activo.id_sat_configautotransporte
                left join public.sat_tipopermiso permiso on permiso.id = con_activo.id_sat_tipopermiso
                inner join public.doc_estatus
                    on doc_estatus.id = log_planifica.id_doc_estatus
                    and case when _id_doc_estatus < 0 then true else doc_estatus.id = _id_doc_estatus end
                -- Una poliza por vehiculo para evitar multiplicar las filas del listado.
                left join lateral (
                    select s.id, s.numero, s.fecha_inicial, s.fecha_final, s.id_hos_seguro_empresa
                    from public.con_activo_seguro s
                    where s.id_con_activo = log_planifica.id_con_activo
                        -- Responsabilidad civil: mismo tipo que Carta Porte XML 3.1.
                        and s.id_con_activo_seguro_tipo = 1
                    order by
                        case when current_date between s.fecha_inicial and s.fecha_final then 0
                             when s.fecha_final < current_date then 1
                             when s.fecha_inicial > current_date then 2 else 3 end,
                        -- Entre vigentes, conservar la prioridad del XML (menor id).
                        case when current_date between s.fecha_inicial and s.fecha_final then s.id end asc,
                        -- Sin cobertura actual, mostrar la ultima vencida antes de una futura.
                        case when s.fecha_final < current_date then s.fecha_final end desc,
                        case when s.fecha_inicial > current_date then s.fecha_inicial end asc,
                        s.id desc
                    limit 1
                ) poliza on true
                left join public.hos_seguro_empresa aseguradora on aseguradora.id = poliza.id_hos_seguro_empresa
                -- Revisar las mismas partidas y catalogos que utiliza el generador del XML.
                left join lateral (
                    select count(*) as total, coalesce(sum(d.peso), 0) as peso,
                        count(*) filter (where cp.peligroso = '1' or
                            (cp.peligroso = '0,1' and d.id_sat_materialpeligroso is not null)) as peligrosas,
                        coalesce(jsonb_agg(jsonb_build_object(
                            'grupo', 'Mercancias', 'codigo', 'PartidaIncompleta',
                            'id_log_planifica_detalle', d.id, 'descripcion', d.descripcion,
                            'campos_faltantes', faltantes.campos
                        ) order by d.id) filter (where cardinality(faltantes.campos) > 0), '[]'::jsonb) as errores
                    from public.log_planifica_detalle d
                    left join public.producto_unidad unidad on unidad.id = d.id_producto_unidad
                    left join public.sat_claveunidad claveunidad on claveunidad.id = unidad.id_sat_claveunidad
                    left join public.sat_claveprodservcp cp on cp.id = d.id_sat_claveprodservcp
                    left join public.sat_materialpeligroso peligro on peligro.id = d.id_sat_materialpeligroso
                    left join public.sat_tipoembalaje embalaje on embalaje.id = d.id_sat_tipoembalaje
                    cross join lateral (
                        select array_remove(array[
                            case when nullif(trim(cp.codigo), '') is null then 'BienesTransp' end,
                            case when nullif(trim(claveunidad.codigo), '') is null then 'ClaveUnidad' end,
                            case when nullif(trim(d.descripcion), '') is null then 'Descripcion' end,
                            case when coalesce(d.cantidad, 0) <= 0 then 'Cantidad' end,
                            case when coalesce(d.peso, 0) <= 0 then 'PesoEnKg' end,
                            case when (cp.peligroso = '1' or (cp.peligroso = '0,1' and d.id_sat_materialpeligroso is not null))
                                and nullif(trim(peligro.codigo), '') is null then 'CveMaterialPeligroso' end,
                            case when (cp.peligroso = '1' or (cp.peligroso = '0,1' and d.id_sat_materialpeligroso is not null))
                                and nullif(trim(embalaje.codigo), '') is null then 'Embalaje' end
                        ], null) as campos
                    ) faltantes
                    where d.id_log_planifica = log_planifica.id
                ) mercancias on true
                cross join lateral (
                    select logistica.validar_cartaporte_timbrado(log_planifica.id)::jsonb as resultado
                    offset 0
                ) especial
                cross join lateral (
                    select coalesce(jsonb_agg(jsonb_build_object('grupo', v.grupo, 'codigo', v.codigo)
                        order by v.orden) filter (where v.falta), '[]'::jsonb) as errores
                    from (values
                        (1, 'Operador', 'SinOperador', operador.id is null),
                        (2, 'Operador', 'SinRFCOperador', operador.id is not null and nullif(trim(operador.rfc), '') is null),
                        (3, 'Operador', 'SinLicencia', operador.id is not null and nullif(trim(operador.licencia), '') is null),
                        (4, 'Operador', 'SinTipoFigura', nullif(trim(figura.codigo), '') is null),
                        (5, 'Transporte', 'SinUnidad', con_activo.id is null),
                        (6, 'Transporte', 'SinPlacas', con_activo.id is not null and nullif(trim(con_activo.matricula), '') is null),
                        (7, 'Transporte', 'SinModelo', con_activo.id is not null and coalesce(con_activo.anio, '') !~ '^[0-9]{4}$'),
                        (8, 'Transporte', 'SinConfiguracion', con_activo.id is not null and nullif(trim(configuracion.codigo), '') is null),
                        (9, 'Transporte', 'SinPermiso', con_activo.id is not null and
                            (nullif(trim(permiso.codigo), '') is null or nullif(trim(con_activo.permiso_sct), '') is null)),
                        (10, 'Transporte', 'SinPesoVehicular', con_activo.id is not null and coalesce(con_activo.pesobruto, 0) <= 0),
                        (11, 'Seguro', 'SinCoberturaActual', poliza.id is null or poliza.fecha_inicial is null
                            or poliza.fecha_final is null or not (current_date between poliza.fecha_inicial and poliza.fecha_final)),
                        (12, 'Seguro', 'PolizaIncompleta', poliza.id is not null and
                            (nullif(trim(poliza.numero), '') is null or nullif(trim(aseguradora.descripcion), '') is null)),
                        (13, 'Ubicaciones', 'OrigenIncompleto', nullif(trim(log_planifica.remitente_nombre), '') is null
                            or nullif(trim(log_planifica.remitente_rfc), '') is null
                            or not exists (select 1 from public.sat_codigopostal cp where cp.codigo = log_planifica.remitente_codigopostal)
                            or not exists (select 1 from public.colonia c where c.id = log_planifica.id_remitente_colonia)
                            or not exists (select 1 from public.municipio m where m.id = log_planifica.id_remitente_municipio)),
                        (14, 'Ubicaciones', 'DestinoIncompleto', nullif(trim(log_planifica.destinatario_nombre), '') is null
                            or nullif(trim(log_planifica.destinatario_rfc), '') is null
                            or not exists (select 1 from public.sat_codigopostal cp where cp.codigo = log_planifica.destinatario_codigopostal)
                            or not exists (select 1 from public.colonia c where c.id = log_planifica.id_destinatario_colonia)
                            or not exists (select 1 from public.municipio m where m.id = log_planifica.id_destinatario_municipio)),
                        (15, 'Ubicaciones', 'FechasIncompletas', log_planifica.fecha_inicial is null or log_planifica.fecha_final is null
                            or log_planifica.hora_inicial is null or log_planifica.hora_final is null),
                        (16, 'Ubicaciones', 'FechasInvertidas', log_planifica.fecha_final + log_planifica.hora_final < log_planifica.fecha_inicial + log_planifica.hora_inicial),
                        (17, 'Ubicaciones', 'SinDistancia', coalesce(log_planifica.distancia, 0) <= 0),
                        (18, 'Mercancias', 'SinMercancias', mercancias.total = 0),
                        (19, 'Especiales', 'SinSeguroAmbiental', mercancias.peligrosas > 0 and not exists (
                            select 1 from public.con_activo_seguro ambiental
                            join public.hos_seguro_empresa ea on ea.id = ambiental.id_hos_seguro_empresa
                            where ambiental.id_con_activo = log_planifica.id_con_activo
                                and ambiental.id_con_activo_seguro_tipo = 2
                                and current_date between ambiental.fecha_inicial and ambiental.fecha_final
                                and nullif(trim(ambiental.numero), '') is not null
                                and nullif(trim(ea.descripcion), '') is not null
                        )),
                        (20, 'Especiales', 'ValidacionNoDisponible',
                            especial.resultado is null or especial.resultado ->> 'valido' is null
                            or jsonb_typeof(especial.resultado -> 'errores') is distinct from 'array'
                            or (especial.resultado ->> 'valido' = 'false' and especial.resultado -> 'errores' = '[]'::jsonb))
                    ) v(orden, grupo, codigo, falta)
                ) basica
                cross join lateral (
                    select basica.errores || mercancias.errores || coalesce((
                        select jsonb_agg(error || jsonb_build_object('grupo', 'Especiales'))
                        from jsonb_array_elements(case when jsonb_typeof(especial.resultado -> 'errores') = 'array'
                            then especial.resultado -> 'errores' else '[]'::jsonb end) error
                    ), '[]'::jsonb) as errores
                ) revision
                cross join lateral (
                    select coalesce(jsonb_agg(jsonb_build_object('grupo', v.grupo, 'codigo', v.codigo)
                        order by v.orden) filter (where v.aplica), '[]'::jsonb) as data
                    from (values
                        (1, 'Seguro', 'SeguroPorVencer', current_date between poliza.fecha_inicial and poliza.fecha_final
                            and poliza.fecha_final <= current_date + 30),
                        (2, 'Seguro', 'SeguroNoCubreViaje', poliza.fecha_inicial is not null and poliza.fecha_final is not null
                            and log_planifica.fecha_inicial is not null and log_planifica.fecha_final is not null
                            and (poliza.fecha_inicial > log_planifica.fecha_inicial or poliza.fecha_final < log_planifica.fecha_final))
                    ) v(orden, grupo, codigo, aplica)
                ) avisos
                cross join (select prefijo from public.doc_tipo where id = 1046) doc_tipo
            where log_planifica.fecha::date between _fecha_inicial and _fecha_final
        ) as datos
    );

    -- Conservar las columnas existentes y agregar los datos de seguro.
    Columns := (
        select array_to_json(array_agg(row_to_json(columnas)))
        from (
            select 'Id' as "headerText", 'id' as "field", '80' as "width", 'link' as enlace union all
            select 'Folio', 'folio', '80', 'link' union all
            select 'Estatus', 'estatus', '80', 'link' union all
            select 'Fecha', 'fecha_inicial', '80', 'link' union all
            select 'Fecha Salida', 'fecha_inicial', '80', 'link' union all
            select 'Fecha Llegada', 'fecha_final', '80', 'link' union all
            select 'Hora Salida', 'hora_inicial', '80', 'link' union all
            select 'Hora Llegada', 'hora_final', '80', 'link' union all
            select 'Hora Inicial', 'folio', '80', 'link' union all
            select 'Seguro (resp. civil)', 'seguro_numero', '170', '' union all
            select 'Aseguradora', 'seguro_aseguradora', '180', '' union all
            select 'Vencimiento seguro', 'seguro_fecha_final', '130', '' union all
            select 'Vigencia seguro', 'seguro_vigencia', '130', '' union all
            select 'Transporte', 'transporte', '130', '' union all
            select 'UUID', 'uuid', '260', '' union all
            select 'Operador', 'operador', '180', '' union all
            select 'Origen', 'origen', '180', '' union all
            select 'Destino', 'destino', '180', '' union all
            select 'Partidas', 'mercancias_partidas', '90', '' union all
            select 'Peso (kg)', 'mercancias_peso_kg', '110', '' union all
            select 'Validacion', 'validacion_estado', '150', '' union all
            select 'Pendientes', 'validacion_pendientes', '90', '' union all
            select 'Avisos', 'validacion_avisos', '90', ''
        ) columnas
    );

    return jsonb_build_object(
        'dataSource', coalesce(DataSource, '[]'::json),
        'columns', coalesce(Columns, '[]'::json)
    );
end;
$$;