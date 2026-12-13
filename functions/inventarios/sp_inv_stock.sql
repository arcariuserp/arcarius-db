/*
funcion  para determinar el id del registro de inv_stock correspondiente a un producto, almacen y ubicacion.
*/

CREATE OR REPLACE FUNCTION public.sp_inv_stock(
    _id_inv_producto bigint,
    _id_inv_almacen bigint,
    _id_inv_ubicacion bigint
)
RETURNS bigint
LANGUAGE plpgsql
AS $$
DECLARE
    _respuesta bigint;
BEGIN
    -- =================================================================================================
    -- Version 11 del proceso de entrada de inventario por compras.
    -- Modelo de saldo:
    --   producto + almacen + ubicacion = un registro unico en public.inv_stock.
    -- 1. Obtiene o crea de forma segura el registro de inv_stock.
    --
    -- La firma no cambia. Por ello, las funciones existentes pueden seguir utilizandola.
    -- ON CONFLICT evita errores cuando dos transacciones intentan crear simultaneamente
    -- el mismo producto, almacen y ubicacion.
    -- =================================================================================================
    IF _id_inv_producto IS NULL
       OR _id_inv_almacen IS NULL
       OR _id_inv_ubicacion IS NULL THEN
        RAISE EXCEPTION SQLSTATE 'E0002' USING
            message = '<span style="font-size:14px">'
                || 'No fue posible identificar el saldo de inventario.'
                || '<br><font color=#8B0000><b>Posible causa:</b></font> '
                || 'El producto, almacen o ubicacion contiene un valor nulo.'
                || '</span>';
    END IF;

    INSERT INTO public.inv_stock (
        id_inv_producto,
        id_inv_almacen,
        id_inv_ubicacion
    )
    VALUES (
        _id_inv_producto,
        _id_inv_almacen,
        _id_inv_ubicacion
    )
    ON CONFLICT (
        id_inv_producto,
        id_inv_almacen,
        id_inv_ubicacion
    )
    DO NOTHING
    RETURNING inv_stock.id
    INTO _respuesta;

    IF _respuesta IS NULL THEN
        SELECT inv_stock.id
        INTO _respuesta
        FROM public.inv_stock
        WHERE inv_stock.id_inv_producto = _id_inv_producto
          AND inv_stock.id_inv_almacen = _id_inv_almacen
          AND inv_stock.id_inv_ubicacion = _id_inv_ubicacion;
    END IF;

    IF _respuesta IS NULL THEN
        RAISE EXCEPTION SQLSTATE 'E0002' USING
            message = '<span style="font-size:14px">'
                || 'No fue posible crear o recuperar el registro de inv_stock.'
                || '<br>Producto: ' || _id_inv_producto
                || '<br>Almacen: ' || _id_inv_almacen
                || '<br>Ubicacion: ' || _id_inv_ubicacion
                || '</span>';
    END IF;

    RETURN _respuesta;
END;
$$;