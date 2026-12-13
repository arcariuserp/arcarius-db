-- Resumen funcional:
-- Expone el listado de consultas de tipo Exportacion (8) asignadas al empleado.
-- PostgreSQL 13+.

create index if not exists idx_rpt_consultor_empleado_empleado_consultor
    on rpt_consultor_empleado (id_rh_empleado, id_rpt_consultor);

create or replace function json_rpt_exportador_listado(_id_rh_empleado bigint)
returns json
language sql
stable
as $$
    select coalesce(array_to_json(array_agg(row_to_json(datos))), '[]'::json)
    from (
        select distinct
            consultor.id,
            consultor.descripcion,
            consultor.observaciones
        from rpt_consultor consultor
        inner join rpt_consultor_empleado permiso
            on permiso.id_rpt_consultor = consultor.id
        where consultor.id_rpt_consultor_tipo = 8
          and permiso.id_rh_empleado = _id_rh_empleado
        order by consultor.descripcion
    ) datos;
$$;

comment on function json_rpt_exportador_listado(bigint) is
    'Consultas de exportacion TXT autorizadas para un empleado.';
