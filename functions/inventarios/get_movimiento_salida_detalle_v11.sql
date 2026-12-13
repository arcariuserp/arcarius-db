/*
funcion para obtener el detalle de un movimiento de salida de inventario.
estos datos son numeros de control como serie, lote, pedimento y fechas de caducidad, fabricacion y pedimento.
ademas de las divisiones de la partida, si es que existen.
*/


CREATE OR REPLACE FUNCTION inventario.get_movimiento_salida_detalle_v11(p_id_doc_compra_detalle bigint, MiCursor refcursor)
RETURNS refcursor
LANGUAGE plpgsql
AS $$
DECLARE
    v_cursor refcursor;
    v_columnas text;
    v_sql text;
BEGIN
    -- Genera una expresión agregada por cada división de la partida.
    -- El nombre de la división se usa como encabezado de columna.
    SELECT string_agg(
        format(
            'MAX(inv_division_catalogo.descripcion)
                FILTER (WHERE inv_division.descripcion = %L) AS %I',
            divisiones.descripcion,
            CASE
                WHEN lower(btrim(divisiones.descripcion)) = ANY (
                    ARRAY[
                        'id',
                        'cantidad',
                        'sale',
                        'entra',
                        'serie',
                        'lote',
                        'pedimento',
                        'fecha_caducidad',
                        'fecha_fabricacion',
                        'fecha_pedimento'
                    ]
                )
                THEN 'division_' || btrim(divisiones.descripcion)
                ELSE btrim(divisiones.descripcion)
            END
        ),
        ', ' ORDER BY divisiones.descripcion
    )
    INTO v_columnas
    FROM (
        SELECT DISTINCT divisiones.catalogo as descripcion
        from public.doc_compra_detalle
            inner join doc_compra_detalle_propiedad_salida on doc_compra_detalle_propiedad_salida.id_doc_compra_detalle = doc_compra_detalle.id
            inner join public.inv_stock_auxiliar on inv_stock_auxiliar.id = doc_compra_detalle_propiedad_salida.id_inv_stock_auxiliar
            inner join lateral (
                select
                    inv_division.descripcion as catalogo,
                    inv_division_catalogo.descripcion as valor
                from public.doc_compra_detalle_division
                    inner join public.inv_division_catalogo on inv_division_catalogo.id = doc_compra_detalle_division.id_inv_division_catalogo
                    inner join public.inv_division on inv_division.id = inv_division_catalogo.id_inv_division
                where
                    doc_compra_detalle_division.id_doc_compra_detalle = inv_stock_auxiliar.id_doc_compra_detalle
            ) as divisiones on true
        where
            doc_compra_detalle_propiedad_salida.id_doc_compra_detalle = p_id_doc_compra_detalle
    ) AS divisiones;

--     select * from doc_compra_detalle_propiedad where id_doc_compra_detalle in(select id from doc_compra_detalle where id_doc_compra_encabezado = 5524);
--     select * from doc_compra_detalle_propiedad_salida where id_doc_compra_detalle in(20436);
    -- Si la partida no tiene divisiones, se devuelve únicamente el conjunto
    -- de columnas fijas.
    v_columnas := COALESCE(v_columnas, '');

    v_sql := format(
        $consulta$
            SELECT
                doc_compra_detalle_propiedad_salida.id,
                doc_compra_detalle_propiedad_salida.cantidad,

                (
                    SELECT inv_ubicacion.descripcion
                    FROM public.inv_ubicacion
                    WHERE inv_ubicacion.id =
                          inv_stock_auxiliar.id_inv_ubicacion
                ) AS sale,

                (
                    SELECT inv_ubicacion.descripcion
                    FROM public.inv_ubicacion
                    WHERE inv_ubicacion.id =
                          doc_compra_detalle_propiedad_salida.id_inv_ubicacion_entra
                ) AS entra,

                inv_stock_auxiliar.ctrl_serie AS serie,
                inv_stock_auxiliar.ctrl_lote AS lote,
                inv_stock_auxiliar.ctrl_pedimento AS pedimento,
                inv_stock_auxiliar.ctrl_fecha_caducidad AS fecha_caducidad,
                inv_stock_auxiliar.ctrl_fecha_fabricacion AS fecha_fabricacion,
                inv_stock_auxiliar.ctrl_fecha_pedimento AS fecha_pedimento
                %s

            FROM public.doc_compra_detalle_propiedad_salida
            INNER JOIN public.inv_stock_auxiliar
                ON inv_stock_auxiliar.id =
                   doc_compra_detalle_propiedad_salida.id_inv_stock_auxiliar

            LEFT JOIN public.doc_compra_detalle_division
                ON doc_compra_detalle_division.id_doc_compra_detalle =
                   inv_stock_auxiliar.id_doc_compra_detalle

            LEFT JOIN public.inv_division_catalogo
                ON inv_division_catalogo.id =
                   doc_compra_detalle_division.id_inv_division_catalogo

            LEFT JOIN public.inv_division
                ON inv_division.id =
                   inv_division_catalogo.id_inv_division

            WHERE doc_compra_detalle_propiedad_salida.id_doc_compra_detalle = $1

            GROUP BY
                doc_compra_detalle_propiedad_salida.id,
                doc_compra_detalle_propiedad_salida.cantidad,
                inv_stock_auxiliar.id_inv_ubicacion,
                doc_compra_detalle_propiedad_salida.id_inv_ubicacion_entra,
                inv_stock_auxiliar.ctrl_serie,
                inv_stock_auxiliar.ctrl_lote,
                inv_stock_auxiliar.ctrl_pedimento,
                inv_stock_auxiliar.ctrl_fecha_caducidad,
                inv_stock_auxiliar.ctrl_fecha_fabricacion,
                inv_stock_auxiliar.ctrl_fecha_pedimento

            ORDER BY doc_compra_detalle_propiedad_salida.id
        $consulta$,
        CASE
            WHEN v_columnas = '' THEN ''
            ELSE ', ' || v_columnas
        END
    );

    -- El nombre único permite abrir más de un cursor en la misma conexión.
--     MiCursor :=
--         'cur_movimiento_detalle_'
--         || pg_backend_pid()
--         || '_'
--         || txid_current();

    OPEN MiCursor FOR EXECUTE v_sql
        USING p_id_doc_compra_detalle;

    RETURN MiCursor;
END;
$$;