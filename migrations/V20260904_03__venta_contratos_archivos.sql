begin;

-- Una emision inmutable por contrato. Las descargas de Word y PDF comparten datos.
create table venta.cliente_contrato_emision (
    id_cliente_contrato_cliente bigint primary key references public.cliente_contrato_cliente(id),
    plantilla bytea not null,
    variables jsonb not null,
    archivo_word bytea not null,
    archivo_pdf bytea not null,
    fecha_registro timestamp not null default now(),
    usuario_registro text not null
);
-- Cada importacion conserva la evidencia anterior. No se eliminan XML FIEL.
create table venta.cliente_contrato_evidencia (
    id bigserial primary key,
    id_cliente_contrato_cliente bigint not null references public.cliente_contrato_cliente(id),
    archivo bytea not null,
    nombre varchar(255) not null,
    sha256 varchar(64),
    fecha_registro timestamp not null default now(),
    usuario_registro text
);
create index on venta.cliente_contrato_evidencia (id_cliente_contrato_cliente, id desc);

create or replace function venta.get_cliente_contratos(p_id_cliente bigint)
returns jsonb stable language sql as $$
    select coalesce(jsonb_agg(to_jsonb(datos) - 'numero' order by datos.fecha_inicia desc, datos.numero desc), '[]'::jsonb)
    from (
        select c.id as numero, c.id::text as id, p.descripcion,
               to_char(c.fecha, 'YYYY-MM-DD') as fecha,
               to_char(c.fecha_inicia, 'YYYY-MM-DD') as fecha_inicia,
               to_char(c.fecha_termina, 'YYYY-MM-DD') as fecha_termina,
               case when c.fecha_inicia > current_date then 'por_iniciar'
                    when c.fecha_termina < current_date then 'vencido' else 'vigente' end as vigencia,
               exists(select 1 from venta.cliente_contrato_emision e where e.id_cliente_contrato_cliente = c.id) as tiene_documentos,
               (exists(select 1 from venta.cliente_contrato_evidencia e where e.id_cliente_contrato_cliente = c.id)
                or coalesce(substring(c.archivo from 1 for 5) = decode('255044462d', 'hex'), false)) as tiene_pdf_firmado
        from public.cliente_contrato_cliente c
        inner join public.cliente_contrato p on p.id = c.id_cliente_contrato
        where c.id_cliente = p_id_cliente
    ) datos;
$$;
commit;
