begin;

create schema if not exists venta;

-- Variables para plantillas Word ${variable}, siguiendo el patron de RH.
-- El parametro corresponde a cliente_contrato_cliente.id (contrato asignado),
-- no a cliente_contrato.id (plantilla). No consulta cliente_contrato_variable.
-- Devuelve SQL NULL si el contrato no existe y JSON null para fecha final abierta.
-- Domicilio: campos del catalogo cliente; no selecciona arbitrariamente una sucursal.
-- Empresa: pendiente de una relacion explicita con el contrato.
create or replace function venta.get_contrato_variables(p_id_cliente_contrato bigint)
returns jsonb
stable
language sql
as $$
    select jsonb_build_object(
        'ContratoDescripcion', coalesce(plantilla.descripcion, ''),
        'ContratoFecha',
            extract(day from contrato.fecha)::integer::text || ' de ' ||
            (select descripcion from public.periodo where id = extract(month from contrato.fecha)) ||
            ' de ' || extract(year from contrato.fecha)::integer::text,
        'ContratoFechaInicial',
            extract(day from contrato.fecha_inicia)::integer::text || ' de ' ||
            (select descripcion from public.periodo where id = extract(month from contrato.fecha_inicia)) ||
            ' de ' || extract(year from contrato.fecha_inicia)::integer::text,
        'ContratoFechaFinal',
            extract(day from contrato.fecha_termina)::integer::text || ' de ' ||
            (select descripcion from public.periodo where id = extract(month from contrato.fecha_termina)) ||
            ' de ' || extract(year from contrato.fecha_termina)::integer::text,
        'ClienteCodigo', coalesce(cliente.codigo, ''),
        'ClienteNombre', concat_ws(' ',
            nullif(trim(cliente.nombre), ''),
            nullif(trim(cliente.paterno), ''),
            nullif(trim(cliente.materno), '')
        ),
        'ClienteRFC', coalesce(cliente.rfc, ''),
        'ClienteDomicilio', concat_ws(', ',
            nullif(concat_ws(' ',
                nullif(trim(cliente.calle), ''),
                nullif(trim(cliente.num_ext), ''),
                nullif(trim(cliente.num_int), '')
            ), ''),
            nullif(trim(cliente.colonia), '')
        ),
        'ClienteCorreo', coalesce(cliente.correo, ''),
        'ClienteTelefono', coalesce(cliente.tel_movil, '')
    )
    from public.cliente_contrato_cliente as contrato
    inner join public.cliente on cliente.id = contrato.id_cliente
    inner join public.cliente_contrato as plantilla on plantilla.id = contrato.id_cliente_contrato
    where contrato.id = p_id_cliente_contrato;
$$;

comment on function venta.get_contrato_variables(bigint) is
'Variables JSONB para Word de contratos de clientes. Recibe cliente_contrato_cliente.id. Fechas en letras mediante periodo; fecha final abierta = JSON null; contrato inexistente = SQL NULL.';

commit;
