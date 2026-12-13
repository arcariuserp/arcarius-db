/*
funcion para normalizar la descripcion de un producto, eliminando acentos, espacios y convirtiendo a minusculas.
*/


CREATE OR REPLACE FUNCTION inventario.normalizar_descripcion_producto(p_descripcion text)
RETURNS text
LANGUAGE sql
IMMUTABLE
STRICT
PARALLEL SAFE
AS $$
    SELECT regexp_replace(
        lower(unaccent('public.unaccent', p_descripcion)),
        '\s+',
        '',
        'g'
    );
$$;