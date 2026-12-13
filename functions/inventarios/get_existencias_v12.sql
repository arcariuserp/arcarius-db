/*
funcion para obtener el listado de existencias de inventario por almacen.
Se aplica la opcion de carga dinamica de columnas por almacen.
*/

CREATE OR REPLACE FUNCTION inventario.get_existencias_v12(
    _id_rh_empleado bigint,
    _id_inv_almacen bigint,
    _descripcion character varying,
    soloexistencia boolean,
    MiCursor refcursor
)
RETURNS refcursor
LANGUAGE plpgsql
AS $$
DECLARE
    _columnas_almacen text;
    _consulta text;
BEGIN
    /*
     * El parámetro _id_rh_empleado se conserva por compatibilidad con
     * la firma actual. Todavía no se utiliza para filtrar almacenes.
     */

    SELECT
        string_agg(
            format(
                'COALESCE(
                    SUM(stock_por_almacen.existencia)
                        FILTER (WHERE stock_por_almacen.id_inv_almacen = %s),
                    0
                )::numeric AS %I',
                inv_almacen.id,
                inv_almacen.descripcion || ' [' || inv_almacen.id || ']'
            ),
            E',\n        '
            ORDER BY inv_almacen.descripcion, inv_almacen.id
        )
    INTO _columnas_almacen
    FROM public.inv_almacen
        inner join public.rh_empleado_almacen
            on rh_empleado_almacen.id_inv_almacen = inv_almacen.id
            and rh_empleado_almacen.id_rh_empleado = _id_rh_empleado
    WHERE
        _id_inv_almacen <= 0
        OR inv_almacen.id = _id_inv_almacen;

    IF _columnas_almacen IS NULL THEN
        RAISE EXCEPTION
            'No se encontraron almacenes para el filtro indicado: %',
            _id_inv_almacen;
    END IF;

    _consulta := format(
        $consulta$
        WITH codigos_producto AS (
            SELECT
                public.inv_producto_codigo.id_inv_producto,
                string_agg(
                    DISTINCT public.inv_producto_codigo.codigo,
                    ', ' ORDER BY public.inv_producto_codigo.codigo
                ) AS codigo
            FROM public.inv_producto_codigo
            GROUP BY public.inv_producto_codigo.id_inv_producto
        ),
        prestamos_por_detalle AS (
            SELECT
                public.inv_prestamo_devolucion.id_inv_prestamo_detalle,
                SUM(public.inv_prestamo_devolucion.cantidad) AS cantidad
            FROM public.inv_prestamo_devolucion
            GROUP BY public.inv_prestamo_devolucion.id_inv_prestamo_detalle
        ),
        prestamos_por_producto AS (
            SELECT
                public.inv_prestamo_detalle.id_inv_producto,
                SUM(
                    public.inv_prestamo_detalle.cantidad
                    - COALESCE(prestamos_por_detalle.cantidad, 0)
                ) AS cantidad
            FROM public.inv_prestamo_detalle
            LEFT JOIN prestamos_por_detalle
                ON prestamos_por_detalle.id_inv_prestamo_detalle
                    = public.inv_prestamo_detalle.id
            GROUP BY public.inv_prestamo_detalle.id_inv_producto
        ),
        stock_por_almacen AS (
            SELECT
                public.inv_stock.id_inv_producto,
                public.inv_stock.id_inv_almacen,
                public.inv_producto.descripcion,
                public.inv_producto.modelo,
                public.producto_unidad_equivale_detalle.descripcion AS unidad,
                public.inv_producto.stock_minimo,
                public.inv_producto.stock_maximo,
                SUM(COALESCE(public.inv_stock.existencia, 0)) AS existencia,
                SUM(COALESCE(public.inv_stock.pedido, 0)) AS pedido,
                SUM(COALESCE(public.inv_stock.preparado, 0)) AS preparado,
                SUM(COALESCE(public.inv_stock.consignacion, 0)) AS consignacion
            FROM public.inv_stock
            INNER JOIN public.inv_producto
                ON public.inv_producto.id = public.inv_stock.id_inv_producto
            INNER JOIN public.producto_unidad_equivale_detalle
                ON public.producto_unidad_equivale_detalle.id
                    = public.inv_producto.id_producto_unidad_equivale_detalle_producto
            WHERE $3 <= 0
               OR public.inv_stock.id_inv_almacen = $3
            GROUP BY
                public.inv_stock.id_inv_producto,
                public.inv_stock.id_inv_almacen,
                public.inv_producto.descripcion,
                public.inv_producto.modelo,
                public.producto_unidad_equivale_detalle.descripcion,
                public.inv_producto.stock_minimo,
                public.inv_producto.stock_maximo
        )
        SELECT
            stock_por_almacen.id_inv_producto AS id,
            COALESCE(codigos_producto.codigo, '')::varchar AS codigo,
            stock_por_almacen.descripcion::varchar AS descripcion,
            stock_por_almacen.unidad::varchar AS unidad,
            %s,
            TRUNC(SUM(stock_por_almacen.pedido), 4)::numeric AS pedido,
            TRUNC(COALESCE(MAX(prestamos_por_producto.cantidad), 0), 4)::numeric
                AS prestamo,
            TRUNC(
                GREATEST(
                    MAX(stock_por_almacen.stock_minimo)
                    - (
                        SUM(stock_por_almacen.existencia)
                        - SUM(stock_por_almacen.pedido)
                        - SUM(stock_por_almacen.preparado)
                    ),
                    0
                )::numeric,
                4
            )::numeric AS abastecer,
            CASE
                WHEN MAX(stock_por_almacen.stock_minimo) >=
                     (
                         SUM(stock_por_almacen.existencia)
                         - SUM(stock_por_almacen.pedido)
                         - SUM(stock_por_almacen.preparado)
                     )
                THEN '{nodo_rojo}' || MAX(stock_por_almacen.stock_minimo)
                ELSE '{nodo_verde}' || MAX(stock_por_almacen.stock_minimo)
            END::varchar AS minimo,
            CASE
                WHEN MAX(stock_por_almacen.stock_maximo) <=
                     (
                         SUM(stock_por_almacen.existencia)
                         - SUM(stock_por_almacen.pedido)
                         - SUM(stock_por_almacen.preparado)
                     )
                THEN '{nodo_rojo}' || MAX(stock_por_almacen.stock_maximo)
                ELSE '{nodo_verde}' || MAX(stock_por_almacen.stock_maximo)
            END::varchar AS maximo,
            TRUNC(
                SUM(stock_por_almacen.existencia)
                - SUM(stock_por_almacen.pedido)
                - COALESCE(MAX(prestamos_por_producto.cantidad), 0)
                - SUM(stock_por_almacen.preparado)
                + SUM(stock_por_almacen.consignacion)::numeric,
                4
            )::numeric AS total
        FROM stock_por_almacen
        LEFT JOIN codigos_producto
            ON codigos_producto.id_inv_producto = stock_por_almacen.id_inv_producto
        LEFT JOIN prestamos_por_producto
            ON prestamos_por_producto.id_inv_producto = stock_por_almacen.id_inv_producto
        WHERE
            (
                COALESCE($1, '') = ''
                OR stock_por_almacen.descripcion ILIKE ('%%' || $1 || '%%')
                OR COALESCE(stock_por_almacen.modelo, '') ILIKE ('%%' || $1 || '%%')
                OR COALESCE(codigos_producto.codigo, '') ILIKE ('%%' || $1 || '%%')
                OR EXISTS (
                    SELECT 1
                    FROM public.inv_almacen
                    WHERE public.inv_almacen.id = stock_por_almacen.id_inv_almacen
                      AND public.inv_almacen.descripcion ILIKE ('%%' || $1 || '%%')
                )
                OR EXISTS (
                    SELECT 1
                    FROM public.inv_producto_catalogo
                    INNER JOIN public.inv_catalogo
                        ON public.inv_catalogo.id
                            = public.inv_producto_catalogo.id_inv_catalogo
                    WHERE public.inv_producto_catalogo.id_inv_producto
                            = stock_por_almacen.id_inv_producto
                      AND public.inv_catalogo.descripcion ILIKE ('%%' || $1 || '%%')
                )
            )
        GROUP BY
            stock_por_almacen.id_inv_producto,
            stock_por_almacen.descripcion,
            stock_por_almacen.unidad,
            codigos_producto.codigo
        HAVING
            NOT $2
            OR SUM(stock_por_almacen.existencia) > 0
        ORDER BY
            stock_por_almacen.descripcion
        $consulta$,
        _columnas_almacen
    );

    OPEN MiCursor FOR EXECUTE _consulta
    USING
        COALESCE(_descripcion, ''),
        COALESCE(soloexistencia, false),
        COALESCE(_id_inv_almacen, -1);

    RETURN MiCursor;
END;
$$;