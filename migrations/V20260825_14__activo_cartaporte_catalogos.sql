begin;

create schema if not exists activo;

create or replace function activo.buscar_catalogo_cartaporte(
    p_tipo text,
    p_referencia text default '',
    p_id bigint default -1
)
returns json
language plpgsql
stable
as $$
declare
    v_resultado json;
begin
    case p_tipo
        when 'clave_producto' then
            select coalesce(json_agg(row_to_json(datos)), '[]'::json)
              into v_resultado
              from (
                select id, codigo, descripcion, peligroso
                  from public.sat_claveprodservcp
                 where (p_id > 0 and id = p_id)
                    or (p_id <= 0 and concat_ws(' ', codigo, descripcion, similares)
                        ilike '%' || coalesce(p_referencia, '') || '%')
                 order by codigo, descripcion
                 limit 50
              ) datos;
        when 'material_peligroso' then
            select coalesce(json_agg(row_to_json(datos)), '[]'::json)
              into v_resultado
              from (
                select id, codigo, descripcion, clase, secundario, nombre_tecnico
                  from public.sat_materialpeligroso
                 where (p_id > 0 and id = p_id)
                    or (p_id <= 0 and concat_ws(' ', codigo, descripcion, nombre_tecnico)
                        ilike '%' || coalesce(p_referencia, '') || '%')
                 order by codigo, descripcion
                 limit 50
              ) datos;
        when 'tipo_embalaje' then
            select coalesce(json_agg(row_to_json(datos)), '[]'::json)
              into v_resultado
              from (
                select id, codigo, descripcion
                  from public.sat_tipoembalaje
                 where (p_id > 0 and id = p_id)
                    or (p_id <= 0 and concat_ws(' ', codigo, descripcion)
                        ilike '%' || coalesce(p_referencia, '') || '%')
                 order by codigo, descripcion
                 limit 100
              ) datos;
        else
            raise exception 'El catalogo SAT solicitado no es valido: %.', p_tipo;
    end case;

    return coalesce(v_resultado, '[]'::json);
end;
$$;

comment on function activo.buscar_catalogo_cartaporte(text, text, bigint) is
    'Busca claves de producto Carta Porte, materiales peligrosos y tipos de embalaje para configurar activos fijos.';

commit;
