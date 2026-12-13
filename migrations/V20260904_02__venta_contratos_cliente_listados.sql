begin;

create schema if not exists venta;

-- Listado por cliente. No interpreta archivo como evidencia PDF: el flujo
-- historico de FIEL tambien almacena XML en esa columna.
create or replace function venta.get_cliente_contratos(p_id_cliente bigint)
returns jsonb
stable
language sql
as $$
    select coalesce(jsonb_agg(to_jsonb(datos) - 'numero' order by datos.fecha_inicia desc, datos.numero desc), '[]'::jsonb)
    from (
        select contrato.id as numero,
               contrato.id::text as id,
               plantilla.descripcion,
               to_char(contrato.fecha, 'YYYY-MM-DD') as fecha,
               to_char(contrato.fecha_inicia, 'YYYY-MM-DD') as fecha_inicia,
               to_char(contrato.fecha_termina, 'YYYY-MM-DD') as fecha_termina,
               case when contrato.fecha_inicia > current_date then 'por_iniciar'
                    when contrato.fecha_termina < current_date then 'vencido'
                    else 'vigente' end as vigencia
        from public.cliente_contrato_cliente contrato
        inner join public.cliente_contrato plantilla on plantilla.id = contrato.id_cliente_contrato
        where contrato.id_cliente = p_id_cliente
    ) datos;
$$;

-- Catalogo de plantillas existente, sin transferir binarios al navegador.
create or replace function venta.get_cliente_contrato_plantillas()
returns jsonb
stable
language sql
as $$
    select coalesce(jsonb_agg(to_jsonb(datos) order by datos.descripcion, datos.id), '[]'::jsonb)
    from (
        select id::text as id, coalesce(descripcion, '') as descripcion
        from public.cliente_contrato
    ) datos;
$$;

commit;
