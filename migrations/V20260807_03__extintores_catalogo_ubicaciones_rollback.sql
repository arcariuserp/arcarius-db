-- Rollback del catalogo administrativo de ubicaciones de extintores.
begin;

drop function if exists activo.con_activo_extintor_ubicacion_estatus(bigint, boolean, bigint, integer);
drop function if exists activo.con_activo_extintor_ubicacion_guardar(jsonb, bigint);
drop function if exists activo.con_activo_extintor_ubicaciones(text, boolean);

drop index if exists ix_ext_ubicacion_padre_activo;
alter table con_activo_extintor_ubicacion drop constraint if exists ck_ext_ubicacion_version;
alter table con_activo_extintor_ubicacion drop column if exists version;

commit;
