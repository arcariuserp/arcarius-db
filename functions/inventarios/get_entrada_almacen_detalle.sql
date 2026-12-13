/*
Funcion de carga detalle de movimientos de inventarios para ENTRADAS O INGRESO A ALMACEN
Se aplica la opcion de carga dinamica de divisiones
*/

CREATE OR REPLACE FUNCTION inventario.get_entrada_almacen_detalle(p_id_doc_compra_detalle bigint, MiCursor refcursor)
RETURNS refcursor
LANGUAGE plpgsql
AS $$
DECLARE
    v_columnas text;
    v_sql text;
BEGIN
    -- Genera una expresión por cada división asociada a la partida.
    SELECT string_agg(
        DISTINCT format(
            'MAX(inv_division_catalogo.descripcion)
                FILTER (
                    WHERE inv_division.descripcion = %L
                ) AS %I',
            inv_division.descripcion,
            CASE
                WHEN lower(btrim(inv_division.descripcion)) = ANY (
                    ARRAY[
                        'id',
                        'ubicacion',
                        'cantidad',
                        'pedimento',
                        'lote',
                        'serie',
                        'fecha_fabricacion',
                        'fecha_caducidad',
                        'fecha_pedimento'
                    ]
                )
                THEN 'division_' || btrim(inv_division.descripcion)
                ELSE btrim(inv_division.descripcion)
            END
        ),
        ', '
    )
    INTO v_columnas
    FROM public.doc_compra_detalle_division
    INNER JOIN public.inv_division_catalogo
        ON inv_division_catalogo.id =
           doc_compra_detalle_division.id_inv_division_catalogo
    INNER JOIN public.inv_division
        ON inv_division.id = inv_division_catalogo.id_inv_division
    WHERE
        doc_compra_detalle_division.id_doc_compra_detalle = p_id_doc_compra_detalle
        AND inv_division.descripcion IS NOT NULL
        AND btrim(inv_division.descripcion) <> '';

    v_sql := format(
        $consulta$
            SELECT
                doc_compra_detalle_propiedad.id,
                inv_ubicacion.descripcion AS ubicacion,
                doc_compra_detalle_propiedad.cantidad,
                doc_compra_detalle_propiedad.pedimento,
                doc_compra_detalle_propiedad.lote,
                doc_compra_detalle_propiedad.serie,
                doc_compra_detalle_propiedad.fecha_fabricacion,
                doc_compra_detalle_propiedad.fecha_caducidad,
                doc_compra_detalle_propiedad.fecha_pedimento
                %s
            FROM public.doc_compra_detalle
            LEFT JOIN public.doc_compra_detalle_propiedad
                ON doc_compra_detalle_propiedad.id_doc_compra_detalle =
                   doc_compra_detalle.id
            LEFT JOIN public.inv_ubicacion
                ON inv_ubicacion.id =
                   doc_compra_detalle_propiedad.id_inv_ubicacion
            LEFT JOIN public.doc_compra_detalle_division
                ON doc_compra_detalle_division.id_doc_compra_detalle =
                   doc_compra_detalle.id
            LEFT JOIN public.inv_division_catalogo
                ON inv_division_catalogo.id =
                   doc_compra_detalle_division.id_inv_division_catalogo
            LEFT JOIN public.inv_division
                ON inv_division.id =
                   inv_division_catalogo.id_inv_division
            WHERE doc_compra_detalle.id = $1
            GROUP BY
                doc_compra_detalle_propiedad.id,
                inv_ubicacion.descripcion,
                doc_compra_detalle_propiedad.cantidad,
                doc_compra_detalle_propiedad.pedimento,
                doc_compra_detalle_propiedad.lote,
                doc_compra_detalle_propiedad.serie,
                doc_compra_detalle_propiedad.fecha_fabricacion,
                doc_compra_detalle_propiedad.fecha_caducidad,
                doc_compra_detalle_propiedad.fecha_pedimento
            ORDER BY doc_compra_detalle_propiedad.id
        $consulta$,
        CASE
            WHEN COALESCE(v_columnas, '') = '' THEN ''
            ELSE ', ' || v_columnas
        END
    );
    --==================================================================================================================
    -- retornamos cursor personalizado, este nombre "MiCursor" es colocado tambien en Arcarius
    --==================================================================================================================
    OPEN MiCursor FOR EXECUTE v_sql USING p_id_doc_compra_detalle;
    RETURN MiCursor;
END;
$$;