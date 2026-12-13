begin;
create or replace function venta.get_contrato_plantillas_catalogo(p_id bigint default null)
returns jsonb stable language sql as $$
    select coalesce(jsonb_agg(to_jsonb(datos) order by datos.descripcion, datos.id), '[]'::jsonb)
    from (
        select p.id::text as id, coalesce(p.descripcion, '') as descripcion,
               to_char(p.fecha_registro, 'YYYY-MM-DD"T"HH24:MI:SS') as fecha_registro,
               coalesce(octet_length(p.archivo), 0) as tamano,
               coalesce(octet_length(p.archivo), 0) > 0 as tiene_word,
               (select count(*) from public.cliente_contrato_cliente c where c.id_cliente_contrato = p.id) as asignaciones
        from public.cliente_contrato p where p_id is null or p.id = p_id
    ) datos;
$$;
commit;
