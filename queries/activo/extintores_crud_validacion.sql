-- Validacion posterior de V20260807_02__extintores_crud_principal.sql.
-- No modifica informacion.

begin;

do $validation$
begin
    if to_regprocedure('activo.con_activo_extintor_activos_disponibles(text,bigint,integer)') is null then
        raise exception 'Falta activo.con_activo_extintor_activos_disponibles(text,bigint,integer).';
    end if;
    if to_regprocedure('activo.con_activo_extintor_guardar(jsonb,bigint)') is null then
        raise exception 'Falta activo.con_activo_extintor_guardar(jsonb,bigint).';
    end if;
end;
$validation$;

select jsonb_build_object(
    'resultado', 'OK',
    'activos_disponibles_muestra', activo.con_activo_extintor_activos_disponibles('', null, 5),
    'funcion_guardar', to_regprocedure('activo.con_activo_extintor_guardar(jsonb,bigint)')::text
) as validacion_extintores_crud;

rollback;
