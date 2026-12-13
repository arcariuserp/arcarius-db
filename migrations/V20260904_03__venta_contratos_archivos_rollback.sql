-- Revertir primero el despliegue de la API y Angular. No elimina evidencias existentes.
begin;
do $$
begin
    if exists (select 1 from venta.cliente_contrato_emision)
       or exists (select 1 from venta.cliente_contrato_evidencia) then
        raise exception 'Existen documentos o evidencias. Respaldar y definir su conservación antes de revertir.';
    end if;
end;
$$;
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


drop table venta.cliente_contrato_evidencia;
drop table venta.cliente_contrato_emision;
commit;
