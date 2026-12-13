-- Validacion posterior a V20260824_06__extintores_reinspecciones_seguimiento.sql
select n.nspname as esquema,
       p.proname as funcion,
       pg_get_function_identity_arguments(p.oid) as argumentos
  from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
 where n.nspname = 'activo'
   and p.proname in (
       'con_activo_extintor_checklist_aplica',
       'con_activo_extintor_inspeccion_carga',
       'con_activo_extintor_inspeccion_guardar',
       'con_activo_extintor_vincular_reinspeccion',
       'con_activo_extintor_normalizar_evidencias',
       'con_activo_extintor_hallazgos',
       'con_activo_extintor_hallazgo_guardar',
       'con_activo_extintor_hallazgo_resolver'
   )
 order by p.proname;

select case when exists (
    select 1 from information_schema.columns
     where table_schema = 'public'
       and table_name = 'con_activo_extintor_hallazgo'
       and column_name = 'version'
) then 'OK' else 'FALTA VERSION' end as estructura_hallazgo;

select activo.con_activo_extintor_hallazgos(null, false) as hallazgos_abiertos;

select case when exists (
    select 1 from information_schema.columns
     where table_schema = 'public'
       and table_name = 'con_activo_extintor_inspeccion'
       and column_name = 'id_con_activo_extintor_inspeccion_origen'
) then 'OK' else 'FALTA COLUMNA DE ORIGEN' end as estructura_reinspeccion;

select case when exists (
    select 1
      from pg_trigger
     where tgrelid = 'public.con_activo_extintor_inspeccion'::regclass
       and tgname = 'trg_ext_insp_vincular_reinspeccion'
       and not tgisinternal
) then 'OK' else 'FALTA TRIGGER DE VINCULACION' end as trigger_reinspeccion;

select count(*) as reinspecciones_heredadas_sin_origen
  from con_activo_extintor_inspeccion
 where tipo = 'REINSPECCION'
   and id_con_activo_extintor_inspeccion_origen is null;

select table_name, column_name, data_type
  from information_schema.columns
 where table_schema = 'public'
   and (table_name, column_name) in (
       ('con_activo_extintor_inspeccion_detalle', 'evidencias'),
       ('con_activo_extintor_hallazgo', 'evidencias_resolucion')
   )
 order by table_name;

select count(*) filter (where nullif(trim(evidencia_referencia), '') is not null) as imagenes_inspeccion_legadas,
       count(*) filter (where jsonb_array_length(evidencias) > 0) as respuestas_con_galeria
  from con_activo_extintor_inspeccion_detalle;

select count(*) filter (where nullif(trim(evidencia_resolucion), '') is not null) as imagenes_hallazgo_legadas,
       count(*) filter (where jsonb_array_length(evidencias_resolucion) > 0) as hallazgos_con_galeria
  from con_activo_extintor_hallazgo;
