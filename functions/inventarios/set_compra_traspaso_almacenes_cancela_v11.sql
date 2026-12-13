/*
funcion para cancelar un traspaso de inventario entre almacenes.
*/

CREATE OR REPLACE FUNCTION inventario.set_compra_traspaso_almacenes_cancela_v11(
    p_id_rh_empleado bigint,
    p_id_doc_compra_encabezado bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    Documento record;
    movimiento record;

    id_doc_compra_estatus_cancela bigint;
    id_inv_stock bigint;

    v_valuacion_ml numeric;
    v_valuacion_me numeric;
    v_existencia numeric;

    v_cantidad_salida_origen numeric := 0;
    v_cantidad_entrada_destino numeric := 0;

    v_registros_entrada_origen bigint := 0;
    v_registros_salida_destino bigint := 0;
BEGIN
    -- Se conserva el parámetro para mantener la firma compatible con
    -- los procesos existentes de Arcarius.
    PERFORM p_id_rh_empleado;

    -- Evita que dos sesiones cancelen simultáneamente el mismo documento.
    PERFORM pg_advisory_xact_lock(p_id_doc_compra_encabezado);

    -- Obtiene los almacenes del encabezado y el estatus actual de cancelación.
    SELECT
        doc_compra_encabezado.id_doc_tipo,
        doc_compra_encabezado.id_doc_estatus,
        doc_compra_encabezado.id_inv_almacen_origen,
        doc_compra_encabezado.id_inv_almacen_destino,
        doc_compra_estatus.id AS id_doc_compra_estatus
    INTO Documento
    FROM public.doc_compra_encabezado
    LEFT JOIN public.doc_compra_estatus
        ON doc_compra_estatus.id_doc_compra_encabezado =
           doc_compra_encabezado.id
        AND doc_compra_estatus.id_doc_estatus =
            doc_compra_encabezado.id_doc_estatus
    WHERE doc_compra_encabezado.id = p_id_doc_compra_encabezado
        AND doc_compra_encabezado.afecta_stock = true
    ORDER BY doc_compra_estatus.id DESC
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING MESSAGE =
                'No se encontró el documento de traspaso o no afecta existencias.';
    END IF;

    IF Documento.id_inv_almacen_origen IS NULL
       OR Documento.id_inv_almacen_destino IS NULL THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING MESSAGE =
                'El encabezado requiere almacén de origen y almacén de destino.';
    END IF;

    IF Documento.id_inv_almacen_origen =
       Documento.id_inv_almacen_destino THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING MESSAGE =
                'El almacén de origen y el de destino deben ser distintos.';
    END IF;

    IF Documento.id_doc_compra_estatus IS NULL THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING MESSAGE =
                'No se encontró el registro del estatus actual del documento.';
    END IF;

    id_doc_compra_estatus_cancela := Documento.id_doc_compra_estatus;

    -- Evita generar dos veces la reversa para el mismo estatus de cancelación.
    IF EXISTS (
        SELECT 1
        FROM public.inv_stock_auxiliar
        INNER JOIN public.doc_compra_detalle
            ON doc_compra_detalle.id =
               inv_stock_auxiliar.id_doc_compra_detalle
        WHERE doc_compra_detalle.id_doc_compra_encabezado =
              p_id_doc_compra_encabezado
            AND inv_stock_auxiliar.id_doc_compra_estatus =
                id_doc_compra_estatus_cancela
            AND (
                (
                    inv_stock_auxiliar.id_inv_almacen =
                        Documento.id_inv_almacen_origen
                    AND inv_stock_auxiliar.entra > 0
                    AND inv_stock_auxiliar.sale = 0
                )
                OR
                (
                    inv_stock_auxiliar.id_inv_almacen =
                        Documento.id_inv_almacen_destino
                    AND inv_stock_auxiliar.sale > 0
                    AND inv_stock_auxiliar.entra = 0
                )
            )
    ) THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING MESSAGE =
                'Ya existen movimientos de reversa para el estatus actual del documento.';
    END IF;

    -- Comprueba que exista movimiento original en ambos almacenes.
    -- Solo considera registros asociados a estatus configurados como traspaso.
    SELECT COALESCE(SUM(inv_stock_auxiliar.sale), 0)
    INTO v_cantidad_salida_origen
    FROM public.inv_stock_auxiliar
    INNER JOIN public.doc_compra_detalle
        ON doc_compra_detalle.id =
           inv_stock_auxiliar.id_doc_compra_detalle
    WHERE doc_compra_detalle.id_doc_compra_encabezado =
          p_id_doc_compra_encabezado
        AND inv_stock_auxiliar.id_inv_almacen =
            Documento.id_inv_almacen_origen
        AND inv_stock_auxiliar.sale > 0
        AND inv_stock_auxiliar.entra = 0
        AND inv_stock_auxiliar.id_doc_compra_estatus IN (
            SELECT doc_compra_estatus.id
            FROM public.doc_compra_estatus
            INNER JOIN public.doc_estatus_tipo
                ON doc_estatus_tipo.id_doc_tipo =
                   Documento.id_doc_tipo
                AND doc_estatus_tipo.id_doc_estatus =
                   doc_compra_estatus.id_doc_estatus
            WHERE doc_compra_estatus.id_doc_compra_encabezado =
                  p_id_doc_compra_encabezado
                AND doc_estatus_tipo.traspaso = true
                AND doc_compra_estatus.id <>
                    id_doc_compra_estatus_cancela
        );

    SELECT COALESCE(SUM(inv_stock_auxiliar.entra), 0)
    INTO v_cantidad_entrada_destino
    FROM public.inv_stock_auxiliar
    INNER JOIN public.doc_compra_detalle
        ON doc_compra_detalle.id =
           inv_stock_auxiliar.id_doc_compra_detalle
    WHERE doc_compra_detalle.id_doc_compra_encabezado =
          p_id_doc_compra_encabezado
        AND inv_stock_auxiliar.id_inv_almacen =
            Documento.id_inv_almacen_destino
        AND inv_stock_auxiliar.entra > 0
        AND inv_stock_auxiliar.sale = 0
        AND inv_stock_auxiliar.id_doc_compra_estatus IN (
            SELECT doc_compra_estatus.id
            FROM public.doc_compra_estatus
            INNER JOIN public.doc_estatus_tipo
                ON doc_estatus_tipo.id_doc_tipo =
                   Documento.id_doc_tipo
                AND doc_estatus_tipo.id_doc_estatus =
                   doc_compra_estatus.id_doc_estatus
            WHERE doc_compra_estatus.id_doc_compra_encabezado =
                  p_id_doc_compra_encabezado
                AND doc_estatus_tipo.traspaso = true
                AND doc_compra_estatus.id <>
                    id_doc_compra_estatus_cancela
        );

    IF v_cantidad_salida_origen <= 0
       OR v_cantidad_entrada_destino <= 0 THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING MESSAGE =
                'No se encontraron los movimientos originales del traspaso para revertir.';
    END IF;

    IF v_cantidad_salida_origen <> v_cantidad_entrada_destino THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING MESSAGE =
                'Las cantidades originales de salida y entrada del traspaso no coinciden.';
    END IF;

    -- Bloquea las capas de entrada del destino para evitar que otra sesión
    -- las consuma mientras se valida y ejecuta la cancelación.
    PERFORM inv_stock_auxiliar.id
    FROM public.inv_stock_auxiliar
    INNER JOIN public.doc_compra_detalle
        ON doc_compra_detalle.id =
           inv_stock_auxiliar.id_doc_compra_detalle
    WHERE doc_compra_detalle.id_doc_compra_encabezado =
          p_id_doc_compra_encabezado
        AND inv_stock_auxiliar.id_inv_almacen =
            Documento.id_inv_almacen_destino
        AND inv_stock_auxiliar.entra > 0
        AND inv_stock_auxiliar.sale = 0
        AND inv_stock_auxiliar.id_doc_compra_estatus IN (
            SELECT doc_compra_estatus.id
            FROM public.doc_compra_estatus
            INNER JOIN public.doc_estatus_tipo
                ON doc_estatus_tipo.id_doc_tipo =
                   Documento.id_doc_tipo
                AND doc_estatus_tipo.id_doc_estatus =
                   doc_compra_estatus.id_doc_estatus
            WHERE doc_compra_estatus.id_doc_compra_encabezado =
                  p_id_doc_compra_encabezado
                AND doc_estatus_tipo.traspaso = true
                AND doc_compra_estatus.id <>
                    id_doc_compra_estatus_cancela
        )
    FOR UPDATE OF inv_stock_auxiliar;

    -- No permite cancelar si alguna capa recibida en destino ya fue consumida.
    IF EXISTS (
        SELECT 1
        FROM public.inv_stock_auxiliar
        INNER JOIN public.doc_compra_detalle
            ON doc_compra_detalle.id =
               inv_stock_auxiliar.id_doc_compra_detalle
        WHERE doc_compra_detalle.id_doc_compra_encabezado =
              p_id_doc_compra_encabezado
            AND inv_stock_auxiliar.id_inv_almacen =
                Documento.id_inv_almacen_destino
            AND inv_stock_auxiliar.entra > 0
            AND inv_stock_auxiliar.sale = 0
            AND inv_stock_auxiliar.saldo < inv_stock_auxiliar.entra
            AND inv_stock_auxiliar.id_doc_compra_estatus IN (
                SELECT doc_compra_estatus.id
                FROM public.doc_compra_estatus
                INNER JOIN public.doc_estatus_tipo
                    ON doc_estatus_tipo.id_doc_tipo =
                       Documento.id_doc_tipo
                    AND doc_estatus_tipo.id_doc_estatus =
                       doc_compra_estatus.id_doc_estatus
                WHERE doc_compra_estatus.id_doc_compra_encabezado =
                      p_id_doc_compra_encabezado
                    AND doc_estatus_tipo.traspaso = true
                    AND doc_compra_estatus.id <>
                        id_doc_compra_estatus_cancela
            )
    ) THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING MESSAGE =
                'No se puede cancelar el traspaso porque parte del material recibido ya fue consumido en el almacén destino.';
    END IF;

    -- Asegura que existan los registros de stock en las ubicaciones donde
    -- se reingresará el material al almacén origen.
    INSERT INTO public.inv_stock (
        id_inv_producto,
        id_inv_almacen,
        id_inv_ubicacion
    )
    SELECT DISTINCT
        inv_stock_auxiliar.id_inv_producto,
        Documento.id_inv_almacen_origen,
        inv_stock_auxiliar.id_inv_ubicacion
    FROM public.inv_stock_auxiliar
    INNER JOIN public.doc_compra_detalle
        ON doc_compra_detalle.id =
           inv_stock_auxiliar.id_doc_compra_detalle
    WHERE doc_compra_detalle.id_doc_compra_encabezado =
          p_id_doc_compra_encabezado
        AND inv_stock_auxiliar.id_inv_almacen =
            Documento.id_inv_almacen_origen
        AND inv_stock_auxiliar.sale > 0
        AND inv_stock_auxiliar.entra = 0
        AND inv_stock_auxiliar.id_doc_compra_estatus IN (
            SELECT doc_compra_estatus.id
            FROM public.doc_compra_estatus
            INNER JOIN public.doc_estatus_tipo
                ON doc_estatus_tipo.id_doc_tipo =
                   Documento.id_doc_tipo
                AND doc_estatus_tipo.id_doc_estatus =
                   doc_compra_estatus.id_doc_estatus
            WHERE doc_compra_estatus.id_doc_compra_encabezado =
                  p_id_doc_compra_encabezado
                AND doc_estatus_tipo.traspaso = true
                AND doc_compra_estatus.id <>
                    id_doc_compra_estatus_cancela
        )
        AND NOT EXISTS (
            SELECT 1
            FROM public.inv_stock
            WHERE inv_stock.id_inv_producto =
                  inv_stock_auxiliar.id_inv_producto
                AND inv_stock.id_inv_almacen =
                    Documento.id_inv_almacen_origen
                AND inv_stock.id_inv_ubicacion =
                    inv_stock_auxiliar.id_inv_ubicacion
        );

    -- Asegura que existan los registros de stock en las ubicaciones del destino
    -- donde se registrará la salida de reversa.
    INSERT INTO public.inv_stock (
        id_inv_producto,
        id_inv_almacen,
        id_inv_ubicacion
    )
    SELECT DISTINCT
        inv_stock_auxiliar.id_inv_producto,
        Documento.id_inv_almacen_destino,
        inv_stock_auxiliar.id_inv_ubicacion
    FROM public.inv_stock_auxiliar
    INNER JOIN public.doc_compra_detalle
        ON doc_compra_detalle.id =
           inv_stock_auxiliar.id_doc_compra_detalle
    WHERE doc_compra_detalle.id_doc_compra_encabezado =
          p_id_doc_compra_encabezado
        AND inv_stock_auxiliar.id_inv_almacen =
            Documento.id_inv_almacen_destino
        AND inv_stock_auxiliar.entra > 0
        AND inv_stock_auxiliar.sale = 0
        AND inv_stock_auxiliar.id_doc_compra_estatus IN (
            SELECT doc_compra_estatus.id
            FROM public.doc_compra_estatus
            INNER JOIN public.doc_estatus_tipo
                ON doc_estatus_tipo.id_doc_tipo =
                   Documento.id_doc_tipo
                AND doc_estatus_tipo.id_doc_estatus =
                   doc_compra_estatus.id_doc_estatus
            WHERE doc_compra_estatus.id_doc_compra_encabezado =
                  p_id_doc_compra_encabezado
                AND doc_estatus_tipo.traspaso = true
                AND doc_compra_estatus.id <>
                    id_doc_compra_estatus_cancela
        )
        AND NOT EXISTS (
            SELECT 1
            FROM public.inv_stock
            WHERE inv_stock.id_inv_producto =
                  inv_stock_auxiliar.id_inv_producto
                AND inv_stock.id_inv_almacen =
                    Documento.id_inv_almacen_destino
                AND inv_stock.id_inv_ubicacion =
                    inv_stock_auxiliar.id_inv_ubicacion
        );

    -- Revierte las salidas originales del almacén origen: crea entradas
    -- con la misma ubicación, costo, moneda y números de control.
    FOR movimiento IN
        SELECT
            inv_stock_auxiliar.id AS id_inv_stock_auxiliar_original,
            inv_stock_auxiliar.id_inv_producto,
            inv_stock_auxiliar.id_inv_ubicacion,
            inv_stock_auxiliar.sale AS cantidad,
            inv_stock_auxiliar.costo_ml,
            inv_stock_auxiliar.costo_me,
            inv_stock_auxiliar.id_fin_moneda,
            inv_stock_auxiliar.tc,
            inv_stock_auxiliar.ctrl_lote,
            inv_stock_auxiliar.ctrl_serie,
            inv_stock_auxiliar.ctrl_pedimento,
            inv_stock_auxiliar.ctrl_fecha_caducidad,
            inv_stock_auxiliar.ctrl_fecha_fabricacion,
            inv_stock_auxiliar.ctrl_fecha_pedimento
        FROM public.inv_stock_auxiliar
        INNER JOIN public.doc_compra_detalle
            ON doc_compra_detalle.id =
               inv_stock_auxiliar.id_doc_compra_detalle
        WHERE doc_compra_detalle.id_doc_compra_encabezado =
              p_id_doc_compra_encabezado
            AND inv_stock_auxiliar.id_inv_almacen =
                Documento.id_inv_almacen_origen
            AND inv_stock_auxiliar.sale > 0
            AND inv_stock_auxiliar.entra = 0
            AND inv_stock_auxiliar.id_doc_compra_estatus IN (
                SELECT doc_compra_estatus.id
                FROM public.doc_compra_estatus
                INNER JOIN public.doc_estatus_tipo
                    ON doc_estatus_tipo.id_doc_tipo =
                       Documento.id_doc_tipo
                    AND doc_estatus_tipo.id_doc_estatus =
                       doc_compra_estatus.id_doc_estatus
                WHERE doc_compra_estatus.id_doc_compra_encabezado =
                      p_id_doc_compra_encabezado
                    AND doc_estatus_tipo.traspaso = true
                    AND doc_compra_estatus.id <>
                        id_doc_compra_estatus_cancela
            )
        ORDER BY inv_stock_auxiliar.id
    LOOP
        SELECT
            inv_stock.id,
            inv_stock.valuacion_ml,
            inv_stock.valuacion_me,
            inv_stock.existencia
        INTO STRICT
            id_inv_stock,
            v_valuacion_ml,
            v_valuacion_me,
            v_existencia
        FROM public.inv_stock
        WHERE inv_stock.id_inv_producto = movimiento.id_inv_producto
            AND inv_stock.id_inv_almacen =
                Documento.id_inv_almacen_origen
            AND inv_stock.id_inv_ubicacion =
                movimiento.id_inv_ubicacion
        FOR UPDATE;

        INSERT INTO public.inv_stock_auxiliar (
            id_inv_stock_auxiliar,
            id_inv_stock,
            id_inv_producto,
            id_inv_almacen,
            id_inv_ubicacion,
            id_doc_compra_detalle,
            id_doc_compra_estatus,
            costo_ml,
            costo_me,
            id_fin_moneda,
            tc,
            valuacion_ml,
            valuacion_me,
            entra,
            sale,
            existencia,
            saldo,
            ctrl_lote,
            ctrl_serie,
            ctrl_pedimento,
            ctrl_fecha_caducidad,
            ctrl_fecha_fabricacion,
            ctrl_fecha_pedimento
        )
        VALUES (
            NULL,
            id_inv_stock,
            movimiento.id_inv_producto,
            Documento.id_inv_almacen_origen,
            movimiento.id_inv_ubicacion,
            (
                SELECT doc_compra_detalle.id
                FROM public.doc_compra_detalle
                WHERE doc_compra_detalle.id_doc_compra_encabezado =
                      p_id_doc_compra_encabezado
                    AND doc_compra_detalle.id_inv_producto =
                        movimiento.id_inv_producto
                ORDER BY doc_compra_detalle.id
                LIMIT 1
            ),
            id_doc_compra_estatus_cancela,
            movimiento.costo_ml,
            movimiento.costo_me,
            movimiento.id_fin_moneda,
            movimiento.tc,
            v_valuacion_ml
                + (movimiento.cantidad * movimiento.costo_ml),
            v_valuacion_me
                + (movimiento.cantidad * movimiento.costo_me),
            movimiento.cantidad,
            0,
            v_existencia + movimiento.cantidad,
            movimiento.cantidad,
            movimiento.ctrl_lote,
            movimiento.ctrl_serie,
            movimiento.ctrl_pedimento,
            movimiento.ctrl_fecha_caducidad,
            movimiento.ctrl_fecha_fabricacion,
            movimiento.ctrl_fecha_pedimento
        );

        v_registros_entrada_origen :=
            v_registros_entrada_origen + 1;
    END LOOP;

    -- Revierte las entradas originales del almacén destino: consume cada capa
    -- recibida por el traspaso y conserva su referencia al auxiliar de origen.
    FOR movimiento IN
        SELECT
            inv_stock_auxiliar.id AS id_inv_stock_auxiliar_original,
            inv_stock_auxiliar.id_inv_producto,
            inv_stock_auxiliar.id_inv_ubicacion,
            inv_stock_auxiliar.entra AS cantidad,
            inv_stock_auxiliar.costo_ml,
            inv_stock_auxiliar.costo_me,
            inv_stock_auxiliar.id_fin_moneda,
            inv_stock_auxiliar.tc,
            inv_stock_auxiliar.ctrl_lote,
            inv_stock_auxiliar.ctrl_serie,
            inv_stock_auxiliar.ctrl_pedimento,
            inv_stock_auxiliar.ctrl_fecha_caducidad,
            inv_stock_auxiliar.ctrl_fecha_fabricacion,
            inv_stock_auxiliar.ctrl_fecha_pedimento
        FROM public.inv_stock_auxiliar
        INNER JOIN public.doc_compra_detalle
            ON doc_compra_detalle.id =
               inv_stock_auxiliar.id_doc_compra_detalle
        WHERE doc_compra_detalle.id_doc_compra_encabezado =
              p_id_doc_compra_encabezado
            AND inv_stock_auxiliar.id_inv_almacen =
                Documento.id_inv_almacen_destino
            AND inv_stock_auxiliar.entra > 0
            AND inv_stock_auxiliar.sale = 0
            AND inv_stock_auxiliar.id_doc_compra_estatus IN (
                SELECT doc_compra_estatus.id
                FROM public.doc_compra_estatus
                INNER JOIN public.doc_estatus_tipo
                    ON doc_estatus_tipo.id_doc_tipo =
                       Documento.id_doc_tipo
                    AND doc_estatus_tipo.id_doc_estatus =
                       doc_compra_estatus.id_doc_estatus
                WHERE doc_compra_estatus.id_doc_compra_encabezado =
                      p_id_doc_compra_encabezado
                    AND doc_estatus_tipo.traspaso = true
                    AND doc_compra_estatus.id <>
                        id_doc_compra_estatus_cancela
            )
        ORDER BY inv_stock_auxiliar.id
    LOOP
        SELECT
            inv_stock.id,
            inv_stock.valuacion_ml,
            inv_stock.valuacion_me,
            inv_stock.existencia
        INTO STRICT
            id_inv_stock,
            v_valuacion_ml,
            v_valuacion_me,
            v_existencia
        FROM public.inv_stock
        WHERE inv_stock.id_inv_producto = movimiento.id_inv_producto
            AND inv_stock.id_inv_almacen =
                Documento.id_inv_almacen_destino
            AND inv_stock.id_inv_ubicacion =
                movimiento.id_inv_ubicacion
        FOR UPDATE;

        INSERT INTO public.inv_stock_auxiliar (
            id_inv_stock_auxiliar,
            id_inv_stock,
            id_inv_producto,
            id_inv_almacen,
            id_inv_ubicacion,
            id_doc_compra_detalle,
            id_doc_compra_estatus,
            costo_ml,
            costo_me,
            id_fin_moneda,
            tc,
            valuacion_ml,
            valuacion_me,
            entra,
            sale,
            existencia,
            saldo,
            ctrl_lote,
            ctrl_serie,
            ctrl_pedimento,
            ctrl_fecha_caducidad,
            ctrl_fecha_fabricacion,
            ctrl_fecha_pedimento
        )
        VALUES (
            movimiento.id_inv_stock_auxiliar_original,
            id_inv_stock,
            movimiento.id_inv_producto,
            Documento.id_inv_almacen_destino,
            movimiento.id_inv_ubicacion,
            (
                SELECT doc_compra_detalle.id
                FROM public.doc_compra_detalle
                WHERE doc_compra_detalle.id_doc_compra_encabezado =
                      p_id_doc_compra_encabezado
                    AND doc_compra_detalle.id_inv_producto =
                        movimiento.id_inv_producto
                ORDER BY doc_compra_detalle.id
                LIMIT 1
            ),
            id_doc_compra_estatus_cancela,
            movimiento.costo_ml,
            movimiento.costo_me,
            movimiento.id_fin_moneda,
            movimiento.tc,
            v_valuacion_ml
                - (movimiento.cantidad * movimiento.costo_ml),
            v_valuacion_me
                - (movimiento.cantidad * movimiento.costo_me),
            0,
            movimiento.cantidad,
            v_existencia - movimiento.cantidad,
            0,
            movimiento.ctrl_lote,
            movimiento.ctrl_serie,
            movimiento.ctrl_pedimento,
            movimiento.ctrl_fecha_caducidad,
            movimiento.ctrl_fecha_fabricacion,
            movimiento.ctrl_fecha_pedimento
        );

        v_registros_salida_destino :=
            v_registros_salida_destino + 1;
    END LOOP;

    RETURN jsonb_build_object(
        'id_doc_compra_encabezado', p_id_doc_compra_encabezado,
        'id_inv_almacen_origen', Documento.id_inv_almacen_origen,
        'id_inv_almacen_destino', Documento.id_inv_almacen_destino,
        'registros_entrada_origen', v_registros_entrada_origen,
        'registros_salida_destino', v_registros_salida_destino,
        'cancelado', true
    );
END;
$$;