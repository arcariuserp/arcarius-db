begin;

create or replace function logistica.validar_cartaporte_timbrado(p_id_log_planifica bigint)
returns json
language sql
stable
as $$
    with base as (
        select value as error
          from jsonb_array_elements(
              coalesce((logistica.validar_cofepris_cartaporte(p_id_log_planifica)::jsonb -> 'errores'), '[]'::jsonb)
          )
    ), internacional as (
        select jsonb_build_object('codigo', 'CP116', 'descripcion', 'Operacion internacional sin regimen aduanero.',
                   'campos_faltantes', jsonb_build_array('RegimenesAduaneros')) as error
          from public.log_planifica p
         where p.id = p_id_log_planifica and coalesce(p.internacional, false)
           and not exists (
               select 1
                 from public.log_planifica_regimen_aduanero r
                 join public.sat_regimen_aduanero regimen on regimen.id = r.id_sat_regimenaduanero
                  and current_date between regimen.inicial and coalesce(regimen.final, current_date)
                where r.id_log_planifica = p.id
           )
        union all
        select jsonb_build_object('codigo', 'CP119', 'descripcion', 'Operacion internacional sin sentido de mercancia.',
                   'campos_faltantes', jsonb_build_array('EntradaSalidaMerc'))
          from public.log_planifica p
         where p.id = p_id_log_planifica and coalesce(p.internacional, false) and p.entrada_salida_merc is null
        union all
        select jsonb_build_object('codigo', 'CP121', 'descripcion', 'Operacion internacional sin pais de origen o destino.',
                   'campos_faltantes', jsonb_build_array('PaisOrigenDestino'))
          from public.log_planifica p
          left join public.pais pais on pais.id = p.id_pais_origen_destino and pais.c_pais is not null
         where p.id = p_id_log_planifica and coalesce(p.internacional, false) and pais.id is null
        union all
        select jsonb_build_object('codigo', 'CP123', 'descripcion', 'Operacion internacional sin via de entrada o salida.',
                   'campos_faltantes', jsonb_build_array('ViaEntradaSalida'))
          from public.log_planifica p
          left join public.sat_cvetransporte via on via.id = p.id_sat_cvetransporte
         where p.id = p_id_log_planifica and coalesce(p.internacional, false) and via.id is null
        union all
        select jsonb_build_object('codigo', case when p.entrada_salida_merc = 'Entrada' then 'CP118' else 'CP169' end,
                   'descripcion', 'Regimen aduanero incompatible con ' || p.entrada_salida_merc || '.',
                   'campos_faltantes', jsonb_build_array(regimen.codigo))
          from public.log_planifica p
          join public.log_planifica_regimen_aduanero relacion on relacion.id_log_planifica = p.id
          join public.sat_regimen_aduanero regimen on regimen.id = relacion.id_sat_regimenaduanero
           and current_date between regimen.inicial and coalesce(regimen.final, current_date)
         where p.id = p_id_log_planifica and coalesce(p.internacional, false)
           and position(p.entrada_salida_merc in regimen.impo_expo) = 0
        union all
        select jsonb_build_object('codigo', 'CP170', 'descripcion', detalle.descripcion,
                   'id_log_planifica_detalle', detalle.id,
                   'campos_faltantes', jsonb_build_array('TipoMateria'))
          from public.log_planifica p
          join public.log_planifica_detalle detalle on detalle.id_log_planifica = p.id
          left join public.log_planifica_detalle_comercio_exterior exterior on exterior.id_log_planifica_detalle = detalle.id
          left join public.sat_tipo_materia tipo on tipo.id = exterior.id_sat_tipomateria
           and current_date between tipo.inicial and coalesce(tipo.final, current_date)
         where p.id = p_id_log_planifica and coalesce(p.internacional, false) and tipo.id is null
        union all
        select jsonb_build_object('codigo', 'CP171', 'descripcion', detalle.descripcion,
                   'id_log_planifica_detalle', detalle.id,
                   'campos_faltantes', jsonb_build_array('DescripcionMateria'))
          from public.log_planifica p
          join public.log_planifica_detalle detalle on detalle.id_log_planifica = p.id
          join public.log_planifica_detalle_comercio_exterior exterior on exterior.id_log_planifica_detalle = detalle.id
          join public.sat_tipo_materia tipo on tipo.id = exterior.id_sat_tipomateria
           and current_date between tipo.inicial and coalesce(tipo.final, current_date)
         where p.id = p_id_log_planifica and coalesce(p.internacional, false)
           and tipo.codigo = '05' and nullif(trim(exterior.descripcion_materia), '') is null
        union all
        select jsonb_build_object('codigo', 'CP172', 'descripcion', detalle.descripcion,
                   'id_log_planifica_detalle', detalle.id,
                   'campos_faltantes', jsonb_build_array('DocumentacionAduanera'))
          from public.log_planifica p
          join public.log_planifica_detalle detalle on detalle.id_log_planifica = p.id
         where p.id = p_id_log_planifica and coalesce(p.internacional, false)
           and p.entrada_salida_merc = 'Entrada'
           and not exists (
               select 1
                 from public.log_planifica_detalle_documentacion_aduanera d
                 join public.sat_documento_aduanero tipo on tipo.id = d.id_sat_documentoaduanero
                  and current_date between tipo.inicial and coalesce(tipo.final, current_date)
                where d.id_log_planifica_detalle = detalle.id
           )
        union all
        select jsonb_build_object('codigo', 'CP173', 'descripcion', detalle.descripcion,
                   'id_log_planifica_detalle', detalle.id,
                   'campos_faltantes', jsonb_build_array('TipoDocumento'))
          from public.log_planifica p
          join public.log_planifica_detalle detalle on detalle.id_log_planifica = p.id
          join public.log_planifica_detalle_documentacion_aduanera doc on doc.id_log_planifica_detalle = detalle.id
          join public.sat_documento_aduanero tipo on tipo.id = doc.id_sat_documentoaduanero
         where p.id = p_id_log_planifica and p.entrada_salida_merc = 'Salida' and tipo.codigo = '01'
        union all
        select jsonb_build_object('codigo', 'CP174', 'descripcion', detalle.descripcion,
                   'id_log_planifica_detalle', detalle.id,
                   'campos_faltantes', jsonb_build_array('NumPedimento'))
          from public.log_planifica_detalle detalle
          join public.log_planifica_detalle_documentacion_aduanera doc on doc.id_log_planifica_detalle = detalle.id
          join public.sat_documento_aduanero tipo on tipo.id = doc.id_sat_documentoaduanero
         where detalle.id_log_planifica = p_id_log_planifica and tipo.codigo = '01'
           and coalesce(doc.num_pedimento, '') !~ '^[0-9]{2}  [0-9]{2}  [0-9]{4}  [0-9]{7}$'
        union all
        select jsonb_build_object('codigo', 'CP175', 'descripcion', detalle.descripcion,
                   'id_log_planifica_detalle', detalle.id,
                   'campos_faltantes', jsonb_build_array('IdentDocAduanero'))
          from public.log_planifica_detalle detalle
          join public.log_planifica_detalle_documentacion_aduanera doc on doc.id_log_planifica_detalle = detalle.id
          join public.sat_documento_aduanero tipo on tipo.id = doc.id_sat_documentoaduanero
         where detalle.id_log_planifica = p_id_log_planifica and tipo.codigo <> '01'
           and nullif(trim(doc.ident_doc_aduanero), '') is null
        union all
        select jsonb_build_object('codigo', 'CP176', 'descripcion', detalle.descripcion,
                   'id_log_planifica_detalle', detalle.id,
                   'campos_faltantes', jsonb_build_array('RFCImpo'))
          from public.log_planifica_detalle detalle
          join public.log_planifica_detalle_documentacion_aduanera doc on doc.id_log_planifica_detalle = detalle.id
          join public.sat_documento_aduanero tipo on tipo.id = doc.id_sat_documentoaduanero
         where detalle.id_log_planifica = p_id_log_planifica and tipo.codigo = '01'
           and coalesce(doc.rfc_impo, '') !~ '^[A-ZÑ&]{3,4}[0-9]{6}[A-Z0-9]{3}$'
        union all
        select jsonb_build_object('codigo', 'CP164', 'descripcion', detalle.descripcion,
                   'id_log_planifica_detalle', detalle.id,
                   'campos_faltantes', jsonb_build_array('PermisoImportacion'))
          from public.log_planifica p
          join public.log_planifica_detalle detalle on detalle.id_log_planifica = p.id
          join public.log_planifica_detalle_cofepris c on c.id_log_planifica_detalle = detalle.id
         where p.id = p_id_log_planifica and p.internacional and p.entrada_salida_merc = 'Entrada'
           and c.sector_cofepris in ('01', '02', '03') and nullif(trim(c.permiso_importacion), '') is null
        union all
        select jsonb_build_object('codigo', 'CP165', 'descripcion', detalle.descripcion,
                   'id_log_planifica_detalle', detalle.id,
                   'campos_faltantes', jsonb_build_array('FolioImpoVUCEM'))
          from public.log_planifica p
          join public.log_planifica_detalle detalle on detalle.id_log_planifica = p.id
          join public.log_planifica_detalle_cofepris c on c.id_log_planifica_detalle = detalle.id
         where p.id = p_id_log_planifica and p.internacional and p.entrada_salida_merc = 'Entrada'
           and c.sector_cofepris in ('01', '02', '04', '05') and nullif(trim(c.folio_impo_vucem), '') is null
        union all
        select jsonb_build_object('codigo', 'CP166', 'descripcion', detalle.descripcion,
                   'id_log_planifica_detalle', detalle.id,
                   'campos_faltantes', jsonb_build_array('RazonSocialEmpImp'))
          from public.log_planifica p
          join public.log_planifica_detalle detalle on detalle.id_log_planifica = p.id
          join public.log_planifica_detalle_cofepris c on c.id_log_planifica_detalle = detalle.id
         where p.id = p_id_log_planifica and p.internacional and p.entrada_salida_merc = 'Entrada'
           and c.sector_cofepris = '04' and nullif(trim(c.razon_social_emp_imp), '') is null
    ), errores as (
        select error from base
        union all
        select error from internacional
    )
    select json_build_object(
        'valido', not exists (select 1 from errores),
        'errores', coalesce((select json_agg(error) from errores), '[]'::json)
    );
$$;

comment on function logistica.validar_cartaporte_timbrado(bigint) is
    'Valida COFEPRIS y comercio exterior conforme CP116-CP176 antes del timbrado.';

commit;
