-- Consulta: validacion posterior a la migracion del modulo de extintores.
-- Modulo: Activo fijo / Extintores.
-- Objetivo: comprobar objetos, semillas, relaciones y funciones sin modificar informacion.
-- Parametros: ninguno.
-- Salida: excepcion ante incumplimiento y un resumen JSON cuando todo es correcto.
-- Tablas involucradas: con_activo y con_activo_extintor_*.
-- Consideraciones: ejecutar despues de V20260806_01__modulo_extintores.sql.

begin;

do $validation$
declare
    v_tabla text;
    v_funcion text;
    v_tipo_activo text;
    v_tipo_extintor text;
    v_tipo_proveedor text;
    v_tipo_servicio_proveedor text;
    v_total integer;
begin
    foreach v_tabla in array array[
        'con_activo_extintor_agente',
        'con_activo_extintor_clase_fuego',
        'con_activo_extintor_estatus',
        'con_activo_extintor_ubicacion',
        'con_activo_extintor',
        'con_activo_extintor_clase',
        'con_activo_extintor_ubicacion_historial',
        'con_activo_extintor_regla',
        'con_activo_extintor_configuracion',
        'con_activo_extintor_inspeccion_opcion',
        'con_activo_extintor_checklist',
        'con_activo_extintor_checklist_detalle',
        'con_activo_extintor_inspeccion',
        'con_activo_extintor_inspeccion_detalle',
        'con_activo_extintor_hallazgo',
        'con_activo_extintor_servicio',
        'con_activo_extintor_eventualidad',
        'con_activo_extintor_movimiento'
    ] loop
        if to_regclass('public.' || v_tabla) is null then
            raise exception 'Falta la tabla public.%', v_tabla;
        end if;
    end loop;

    foreach v_funcion in array array[
        'activo.con_activo_extintor_vencimientos(bigint)',
        'activo.con_activo_extintor_catalogos()',
        'activo.con_activo_extintor_proveedores(text,integer)',
        'activo.con_activo_extintor_carga(bigint)',
        'activo.con_activo_extintor_identificar(uuid)',
        'activo.con_activo_extintor_listado(text,bigint,bigint,boolean,integer,integer)',
        'activo.con_activo_extintor_dashboard()',
        'activo.con_activo_extintor_inspecciones_pendientes(date,bigint)',
        'activo.con_activo_extintor_historial(bigint,integer)',
        'activo.con_activo_extintor_reporte_mensual(integer,integer,bigint)',
        'activo.con_activo_extintor_proteger_cierre()',
        'activo.con_activo_extintor_proteger_detalle()',
        'activo.con_activo_extintor_proteger_checklist()'
    ] loop
        if to_regprocedure(v_funcion) is null then
            raise exception 'Falta la funcion %', v_funcion;
        end if;
    end loop;

    select format_type(a.atttypid, a.atttypmod)
      into v_tipo_activo
      from pg_attribute a
     where a.attrelid = 'public.con_activo'::regclass
       and a.attname = 'id'
       and a.attnum > 0
       and not a.attisdropped;

    select format_type(a.atttypid, a.atttypmod)
      into v_tipo_extintor
      from pg_attribute a
     where a.attrelid = 'public.con_activo_extintor'::regclass
       and a.attname = 'id_con_activo'
       and a.attnum > 0
       and not a.attisdropped;

    if v_tipo_activo is distinct from v_tipo_extintor then
        raise exception 'Tipos incompatibles: con_activo.id=%, con_activo_extintor.id_con_activo=%',
            v_tipo_activo, v_tipo_extintor;
    end if;

    if to_regclass('public.proveedor') is null then
        raise exception 'Falta el catalogo public.proveedor.';
    end if;

    select format_type(a.atttypid, a.atttypmod)
      into v_tipo_proveedor
      from pg_attribute a
     where a.attrelid = 'public.proveedor'::regclass
       and a.attname = 'id'
       and a.attnum > 0
       and not a.attisdropped;

    select format_type(a.atttypid, a.atttypmod)
      into v_tipo_servicio_proveedor
      from pg_attribute a
     where a.attrelid = 'public.con_activo_extintor_servicio'::regclass
       and a.attname = 'id_proveedor'
       and a.attnum > 0
       and not a.attisdropped;

    if v_tipo_proveedor is distinct from v_tipo_servicio_proveedor then
        raise exception 'Tipos incompatibles: proveedor.id=%, con_activo_extintor_servicio.id_proveedor=%',
            v_tipo_proveedor, v_tipo_servicio_proveedor;
    end if;

    if not exists (
        select 1
          from pg_constraint
         where conrelid = 'public.con_activo_extintor_servicio'::regclass
           and conname = 'fk_ext_serv_proveedor'
           and contype = 'f'
    ) then
        raise exception 'Falta la llave foranea fk_ext_serv_proveedor hacia public.proveedor.';
    end if;

    select count(*) into v_total from con_activo_extintor_agente where activo;
    if v_total < 8 then
        raise exception 'Se esperaban al menos 8 agentes activos y se encontraron %.', v_total;
    end if;

    select count(*) into v_total from con_activo_extintor_clase_fuego where activo;
    if v_total <> 5 then
        raise exception 'Se esperaban 5 clases de fuego y se encontraron %.', v_total;
    end if;

    select count(*) into v_total from con_activo_extintor_inspeccion_opcion where activo;
    if v_total < 17 then
        raise exception 'Se esperaban al menos 17 opciones de inspeccion y se encontraron %.', v_total;
    end if;

    select count(*)
      into v_total
      from con_activo_extintor_checklist_detalle detalle
      join con_activo_extintor_checklist checklist
        on checklist.id = detalle.id_con_activo_extintor_checklist
     where checklist.codigo = 'NOM002_MENSUAL'
       and checklist.version = 1
       and checklist.estatus = 'PUBLICADO'
       and detalle.activo;

    if v_total < 17 then
        raise exception 'El checklist NOM002_MENSUAL v1 no contiene sus 17 opciones.';
    end if;

    if not exists (
        select 1
          from con_activo_extintor_configuracion
         where codigo = 'GENERAL' and activo and anios_retencion_evidencia >= 3
    ) then
        raise exception 'Falta la configuracion GENERAL o su retencion es menor de tres anios.';
    end if;

    if not exists (
        select 1
          from pg_constraint
         where conrelid = 'public.con_activo_extintor'::regclass
           and conname = 'fk_ext_con_activo'
           and contype = 'f'
    ) then
        raise exception 'Falta la llave foranea fk_ext_con_activo.';
    end if;

    if not exists (
        select 1
          from pg_trigger
         where tgrelid = 'public.con_activo_extintor_inspeccion'::regclass
           and tgname = 'trg_ext_insp_proteger_cierre'
           and not tgisinternal
    ) then
        raise exception 'Falta el trigger de proteccion de inspecciones cerradas.';
    end if;
end;
$validation$;

select jsonb_build_object(
    'resultado', 'OK',
    'fecha_validacion', current_timestamp,
    'tablas_extintores', (
        select count(*)
          from pg_class tabla
          join pg_namespace esquema on esquema.oid = tabla.relnamespace
         where esquema.nspname = 'public'
           and tabla.relkind = 'r'
           and tabla.relname like 'con_activo_extintor%'
    ),
    'funciones_activo_extintores', (
        select count(*)
          from pg_proc funcion
          join pg_namespace esquema on esquema.oid = funcion.pronamespace
         where esquema.nspname = 'activo'
           and funcion.proname like 'con_activo_extintor%'
    ),
    'agentes', (select count(*) from con_activo_extintor_agente where activo),
    'clases_fuego', (select count(*) from con_activo_extintor_clase_fuego where activo),
    'opciones_inspeccion', (select count(*) from con_activo_extintor_inspeccion_opcion where activo),
    'catalogos', activo.con_activo_extintor_catalogos(),
    'proveedores_muestra', activo.con_activo_extintor_proveedores('', 5),
    'dashboard', activo.con_activo_extintor_dashboard(),
    'pendientes_mes_actual', activo.con_activo_extintor_inspecciones_pendientes(
        date_trunc('month', current_date)::date,
        null
    ),
    'reporte_mes_actual', activo.con_activo_extintor_reporte_mensual(
        extract(year from current_date)::integer,
        extract(month from current_date)::integer,
        null
    )
) as validacion_extintores;

rollback;
