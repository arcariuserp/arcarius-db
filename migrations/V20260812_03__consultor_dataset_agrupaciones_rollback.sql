-- Revierte los metadatos de agrupacion; la funcion original de seis parametros permanece disponible.

drop function if exists json_rpt_dataset_ejecutar(
    bigint, bigint, jsonb, jsonb, integer, integer, jsonb, jsonb
);

create or replace function json_rpt_dataset_detalle(_id_rh_empleado bigint, _id_rpt_dataset bigint)
returns json
language sql
stable
as $$
    select coalesce(
        (
            select json_build_object(
                'id', dataset.id,
                'descripcion', dataset.descripcion,
                'observaciones', dataset.observaciones,
                'campos', coalesce((
                    select json_agg(row_to_json(campos))
                    from (
                        select campo.campo, campo.descripcion, campo.tipo_dato,
                            campo.visible, campo.filtrable, campo.multiple,
                            campo.opciones
                        from rpt_dataset_campo campo
                        where campo.id_rpt_dataset = dataset.id
                        order by campo.orden, campo.descripcion
                    ) campos
                ), '[]'::json)
            )
            from rpt_dataset dataset
            inner join rpt_dataset_empleado permiso
                on permiso.id_rpt_dataset = dataset.id
            where dataset.id = _id_rpt_dataset
              and dataset.activo
              and permiso.id_rh_empleado = _id_rh_empleado
        ),
        '{}'::json
    );
$$;

alter table rpt_dataset_campo
    drop constraint if exists ck_rpt_dataset_campo_agregaciones_json;

alter table rpt_dataset_campo
    drop column if exists agregaciones,
    drop column if exists agregable,
    drop column if exists agrupable;
