-- Rollback de V20260807_02__extintores_crud_principal.sql
-- No elimina datos; solamente retira las funciones agregadas por esta version.

begin;

drop function if exists activo.con_activo_extintor_guardar(jsonb, bigint);
drop function if exists activo.con_activo_extintor_activos_disponibles(text, bigint, integer);

commit;
