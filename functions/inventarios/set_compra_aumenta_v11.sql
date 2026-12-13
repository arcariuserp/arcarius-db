/*
funcion para procesar entradas de inventario a partir de un documento de compra.
*/

CREATE OR REPLACE FUNCTION inventario.set_compra_aumenta_v11(
    p_id_rh_empleado bigint,
    p_id_doc_compra_encabezado bigint
)
RETURNS bigint
LANGUAGE plpgsql
AS $$
DECLARE
    Documento record;
    Registro record;
    Movimiento record;
    StockActual record;

    v_id_inv_stock bigint;
    v_cantidad_propiedad numeric;
    v_cantidad_total numeric;
    v_cantidad_procesada numeric;
    v_cantidad_movimiento numeric;
BEGIN
    -- =============================================================================================
    -- Nombre: Jose Angeles
    -- Version: 11
    -- Fecha: 2026-09-25
    --
    -- Observaciones:
    --   * Procesa saldos por producto, almacen y ubicacion.
    --   * Respeta doc_compra_detalle.afecta_inventario.
    --   * Utiliza el proyecto registrado en doc_compra_encabezado.id_crm_proyecto.
    --   * Evita duplicar movimientos del mismo detalle y estatus.
    --   * Bloquea inv_stock antes de calcular existencia y valuacion.
    --   * Procesa secuencialmente cada propiedad o entrada sencilla.
    -- =============================================================================================

    -- Se conserva para compatibilidad y para una futura auditoria por empleado.
    PERFORM p_id_rh_empleado;

    -- Evita que el mismo documento se procese simultaneamente.
    PERFORM pg_advisory_xact_lock(p_id_doc_compra_encabezado);

    -- =============================================================================================
    -- Validacion general de cantidades.
    -- =============================================================================================
    IF EXISTS (
        SELECT 1
        FROM public.doc_compra_detalle
        WHERE doc_compra_detalle.id_doc_compra_encabezado = p_id_doc_compra_encabezado
          AND coalesce(doc_compra_detalle.afecta_inventario, true)
          AND doc_compra_detalle.cantidad <= 0
    ) THEN
        RAISE EXCEPTION SQLSTATE 'E0005' USING
            message = '<span style="font-size:14px">'
                || 'Dentro del documento existen partidas con cantidades igual o menor a cero.'
                || '<br><font color=#8B0000><b>Posible solucion:</b></font> '
                || 'Corregir la cantidad o eliminar la partida.'
                || '</span>';
    END IF;

    -- =============================================================================================
    -- Identificacion del ultimo registro correspondiente al estatus actual del documento.
    -- =============================================================================================
    SELECT
        doc_compra_estatus.id AS id_doc_compra_estatus,
        doc_estatus_tipo.aumenta,
        doc_compra_encabezado.id_inv_almacen as id_inv_almacen_entra,
        coalesce(doc_estatus_tipo.factor_conversion_entra, false) AS factor_entra,
        doc_compra_encabezado.id_doc_estatus,
        doc_compra_encabezado.id_fin_moneda,
        doc_compra_encabezado.id_crm_proyecto
    INTO Documento
    FROM public.doc_estatus_tipo
        INNER JOIN public.doc_compra_encabezado
            ON doc_compra_encabezado.id_doc_tipo = doc_estatus_tipo.id_doc_tipo
           AND doc_compra_encabezado.id_doc_estatus = doc_estatus_tipo.id_doc_estatus
        INNER JOIN public.doc_compra_estatus
            ON doc_compra_estatus.id_doc_compra_encabezado = doc_compra_encabezado.id
           AND doc_compra_estatus.id_doc_estatus = doc_estatus_tipo.id_doc_estatus
    WHERE doc_compra_encabezado.id = p_id_doc_compra_encabezado
      AND doc_compra_encabezado.afecta_stock = true
    ORDER BY doc_compra_estatus.id DESC
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION SQLSTATE 'E0002' USING
            message = '<span style="font-size:14px">'
                || '<b>No fue posible identificar la configuracion de entrada de inventario.</b>'
                || '<br><font color=#8B0000><b>Posibles causas:</b></font> '
                || 'El documento no afecta inventario o no tiene un estatus vigente configurado.'
                || '</span>';
    END IF;

    IF Documento.aumenta IS DISTINCT FROM true THEN
        RAISE EXCEPTION SQLSTATE 'E0002' USING
            message = '<span style="font-size:14px; color:blue">'
                || '<b>Configuracion de movimientos</b>'
                || '</span><br>'
                || '<span style="font-size:12px; color:#8B0000">'
                || 'El estatus actual no esta configurado para aumentar existencias.'
                || '</span>';
    END IF;

    IF Documento.id_inv_almacen_entra IS NULL THEN
        RAISE EXCEPTION SQLSTATE 'E0002' USING
            message = '<span style="font-size:14px; color:blue">'
                || '<b>Configuracion de movimientos</b>'
                || '</span><br>'
                || '<span style="font-size:12px; color:#8B0000">'
                || 'Para aumentar existencias se requiere un almacen de entrada.'
                || '</span>';
    END IF;

    -- =============================================================================================
    -- Productos inventariables que afectan el inventario.
    -- =============================================================================================
    FOR Registro IN
        SELECT
            doc_compra_detalle.id AS id_doc_compra_detalle,
            doc_compra_detalle.id_inv_producto,
            doc_compra_detalle.cantidad,
            doc_compra_detalle.id_inv_ubicacion_entra,
            doc_compra_detalle.tc,
            doc_compra_detalle.costo_ml,
            doc_compra_detalle.costo_me,
            inv_producto.descripcion,
            inv_producto.ctrl_serie,
            (
                coalesce(inv_producto.ctrl_pedimento, false)
                OR coalesce(inv_producto.ctrl_serie, false)
                OR coalesce(inv_producto.ctrl_lote, false)
                OR coalesce(inv_producto.ctrl_fecha_fabricacion, false)
                OR coalesce(inv_producto.ctrl_fecha_caducidad, false)
                OR coalesce(inv_producto.ctrl_fecha_pedimento, false)
            ) AS control,
            producto_unidad_equivale_detalle.id AS id_producto_unidad_equivale_detalle,
            coalesce(producto_unidad_equivale_detalle.cantidad_equivale, 1)
                * CASE
                    WHEN Documento.factor_entra THEN
                        coalesce(inv_producto.factor_conversion, 1)
                    ELSE 1
                  END AS factor_movimiento
        FROM public.doc_compra_detalle
            INNER JOIN public.inv_producto
                ON inv_producto.id = doc_compra_detalle.id_inv_producto
               AND inv_producto.id_inv_producto_tipo = 1
            LEFT JOIN public.producto_unidad_equivale_detalle
                ON producto_unidad_equivale_detalle.id = coalesce(
                    doc_compra_detalle.id_producto_unidad_equivale_detalle,
                    inv_producto.id_producto_unidad_equivale_detalle_entrada
                )
        WHERE doc_compra_detalle.id_doc_compra_encabezado = p_id_doc_compra_encabezado
          AND coalesce(doc_compra_detalle.afecta_inventario, true)
        ORDER BY doc_compra_detalle.id
    LOOP
        IF Registro.id_inv_ubicacion_entra IS NULL THEN
            RAISE EXCEPTION SQLSTATE 'E0002' USING
                message = '<span style="font-size:14px">'
                    || 'El producto no tiene configurada una ubicacion de entrada.'
                    || '<br>Producto: ' || Registro.descripcion
                    || '</span>';
        END IF;

        IF Registro.id_producto_unidad_equivale_detalle IS NULL THEN
            RAISE EXCEPTION SQLSTATE 'E0002' USING
                message = '<span style="font-size:14px">'
                    || 'El producto no tiene configurada una equivalencia de unidad de entrada.'
                    || '<br>Producto: ' || Registro.descripcion
                    || '</span>';
        END IF;

        IF Registro.factor_movimiento IS NULL OR Registro.factor_movimiento <= 0 THEN
            RAISE EXCEPTION SQLSTATE 'E0002' USING
                message = '<span style="font-size:14px">'
                    || 'El factor de conversion de entrada debe ser mayor a cero.'
                    || '<br>Producto: ' || Registro.descripcion
                    || '</span>';
        END IF;

        v_cantidad_total := Registro.cantidad * Registro.factor_movimiento;

        -- -----------------------------------------------------------------------------------------
        -- Idempotencia por detalle y por registro del estatus actual.
        -- -----------------------------------------------------------------------------------------
        SELECT coalesce(sum(inv_stock_auxiliar.entra), 0)
        INTO v_cantidad_procesada
        FROM public.inv_stock_auxiliar
        WHERE inv_stock_auxiliar.id_doc_compra_detalle = Registro.id_doc_compra_detalle
          AND inv_stock_auxiliar.id_doc_compra_estatus = Documento.id_doc_compra_estatus
          AND inv_stock_auxiliar.id_inv_almacen = Documento.id_inv_almacen_entra
          AND inv_stock_auxiliar.entra > 0;

        IF v_cantidad_procesada = v_cantidad_total THEN
            CONTINUE;
        ELSIF v_cantidad_procesada <> 0 THEN
            RAISE EXCEPTION SQLSTATE 'E0002' USING
                message = '<span style="font-size:14px">'
                    || 'El detalle tiene una entrada parcial previamente registrada.'
                    || '<br>Producto: ' || Registro.descripcion
                    || '<br>Cantidad esperada: ' || v_cantidad_total
                    || '<br>Cantidad procesada: ' || v_cantidad_procesada
                    || '<br><font color=#8B0000><b>Posible solucion:</b></font> '
                    || 'Revisar los movimientos auxiliares antes de volver a procesar.'
                    || '</span>';
        END IF;

        -- -----------------------------------------------------------------------------------------
        -- Las cantidades de propiedades se validan en la unidad capturada en el documento.
        -- La conversion a unidad de inventario se realiza posteriormente una sola vez.
        -- -----------------------------------------------------------------------------------------
        IF Registro.control THEN
            SELECT coalesce(sum(doc_compra_detalle_propiedad.cantidad), 0)
            INTO v_cantidad_propiedad
            FROM public.doc_compra_detalle_propiedad
            WHERE doc_compra_detalle_propiedad.id_doc_compra_detalle = Registro.id_doc_compra_detalle;

            IF v_cantidad_propiedad <> Registro.cantidad THEN
                RAISE EXCEPTION SQLSTATE 'E0002' USING
                    message = '<span style="font-size:14px">'
                        || 'La cantidad de series, lotes, pedimentos o controles no coincide con el detalle.'
                        || '<br>Producto: ' || Registro.descripcion
                        || '<br>Cantidad del detalle: ' || Registro.cantidad
                        || '<br>Cantidad con control: ' || v_cantidad_propiedad
                        || '<br><font color=#8B0000><b>Posible solucion:</b></font> '
                        || 'Revisar las propiedades capturadas para la entrada.'
                        || '</span>';
            END IF;
        END IF;

        -- -----------------------------------------------------------------------------------------
        -- Productos controlados: un movimiento por propiedad.
        -- Productos sencillos: un movimiento con la cantidad completa del detalle.
        -- -----------------------------------------------------------------------------------------
        FOR Movimiento IN
            WITH movimientos AS (
                SELECT
                    doc_compra_detalle_propiedad.id AS id_doc_compra_detalle_propiedad,
                    doc_compra_detalle_propiedad.cantidad AS cantidad_documento,
                    coalesce(
                        doc_compra_detalle_propiedad.id_inv_ubicacion,
                        Registro.id_inv_ubicacion_entra
                    ) AS id_inv_ubicacion,
                    doc_compra_detalle_propiedad.serie AS ctrl_serie,
                    doc_compra_detalle_propiedad.pedimento AS ctrl_pedimento,
                    doc_compra_detalle_propiedad.lote AS ctrl_lote,
                    doc_compra_detalle_propiedad.fecha_fabricacion AS ctrl_fecha_fabricacion,
                    doc_compra_detalle_propiedad.fecha_caducidad AS ctrl_fecha_caducidad,
                    doc_compra_detalle_propiedad.fecha_pedimento AS ctrl_fecha_pedimento,
                    doc_compra_detalle_propiedad.id AS orden
                FROM public.doc_compra_detalle_propiedad
                WHERE Registro.control
                  AND doc_compra_detalle_propiedad.id_doc_compra_detalle = Registro.id_doc_compra_detalle

                UNION ALL

                SELECT
                    NULL::bigint AS id_doc_compra_detalle_propiedad,
                    Registro.cantidad AS cantidad_documento,
                    Registro.id_inv_ubicacion_entra AS id_inv_ubicacion,
                    NULL::varchar AS ctrl_serie,
                    NULL::varchar AS ctrl_pedimento,
                    NULL::varchar AS ctrl_lote,
                    NULL::date AS ctrl_fecha_fabricacion,
                    NULL::date AS ctrl_fecha_caducidad,
                    NULL::date AS ctrl_fecha_pedimento,
                    Registro.id_doc_compra_detalle AS orden
                WHERE NOT Registro.control
            )
            SELECT
                movimientos.id_doc_compra_detalle_propiedad,
                movimientos.cantidad_documento,
                movimientos.id_inv_ubicacion,
                movimientos.ctrl_serie,
                movimientos.ctrl_pedimento,
                movimientos.ctrl_lote,
                movimientos.ctrl_fecha_fabricacion,
                movimientos.ctrl_fecha_caducidad,
                movimientos.ctrl_fecha_pedimento
            FROM movimientos
            ORDER BY movimientos.orden
        LOOP
            IF Movimiento.id_inv_ubicacion IS NULL THEN
                RAISE EXCEPTION SQLSTATE 'E0002' USING
                    message = '<span style="font-size:14px">'
                        || 'Una partida de entrada no tiene ubicacion asignada.'
                        || '<br>Producto: ' || Registro.descripcion
                        || '</span>';
            END IF;

            IF Movimiento.cantidad_documento IS NULL
               OR Movimiento.cantidad_documento <= 0 THEN
                RAISE EXCEPTION SQLSTATE 'E0002' USING
                    message = '<span style="font-size:14px">'
                        || 'La cantidad de una partida de entrada debe ser mayor a cero.'
                        || '<br>Producto: ' || Registro.descripcion
                        || '</span>';
            END IF;

            v_cantidad_movimiento := Movimiento.cantidad_documento * Registro.factor_movimiento;

            -- El trigger exige una unidad por movimiento cuando el producto controla serie.
            IF coalesce(Registro.ctrl_serie, false)
               AND v_cantidad_movimiento <> 1 THEN
                RAISE EXCEPTION SQLSTATE 'E0002' USING
                    message = '<span style="font-size:14px">'
                        || 'Cada numero de serie debe generar una entrada exactamente igual a uno.'
                        || '<br>Producto: ' || Registro.descripcion
                        || '<br>Cantidad calculada: ' || v_cantidad_movimiento
                        || '</span>';
            END IF;

            -- Obtiene o crea el saldo para la ubicacion especifica.
            SELECT public.sp_inv_stock(
                Registro.id_inv_producto,
                Documento.id_inv_almacen_entra,
                Movimiento.id_inv_ubicacion
            )
            INTO v_id_inv_stock;

            -- Serializa las afectaciones sobre el mismo producto, almacen y ubicacion.
            SELECT
                inv_stock.existencia,
                inv_stock.valuacion_ml,
                inv_stock.valuacion_me
            INTO StockActual
            FROM public.inv_stock
            WHERE inv_stock.id = v_id_inv_stock
            FOR UPDATE;

            IF NOT FOUND THEN
                RAISE EXCEPTION SQLSTATE 'E0002' USING
                    message = '<span style="font-size:14px">'
                        || 'No fue posible recuperar el saldo de inventario creado para la entrada.'
                        || '<br>Producto: ' || Registro.descripcion
                        || '<br>Almacen: ' || Documento.id_inv_almacen_entra
                        || '<br>Ubicacion: ' || Movimiento.id_inv_ubicacion
                        || '</span>';
            END IF;

            INSERT INTO public.inv_stock_auxiliar (
                id_inv_stock,
                id_inv_producto,
                id_inv_almacen,
                id_inv_ubicacion,
                id_doc_compra_detalle,
                id_crm_proyecto,
                valuacion_ml,
                valuacion_me,
                entra,
                sale,
                existencia,
                saldo,
                id_doc_compra_estatus,
                id_fin_moneda,
                tc,
                costo_ml,
                costo_me,
                ctrl_serie,
                ctrl_pedimento,
                ctrl_lote,
                ctrl_fecha_fabricacion,
                ctrl_fecha_caducidad,
                ctrl_fecha_pedimento
            )
            VALUES (
                v_id_inv_stock,
                Registro.id_inv_producto,
                Documento.id_inv_almacen_entra,
                Movimiento.id_inv_ubicacion,
                Registro.id_doc_compra_detalle,
                Documento.id_crm_proyecto,
                coalesce(StockActual.valuacion_ml, 0)
                    + (v_cantidad_movimiento * coalesce(Registro.costo_ml, 0)),
                coalesce(StockActual.valuacion_me, 0)
                    + (v_cantidad_movimiento * coalesce(Registro.costo_me, 0)),
                v_cantidad_movimiento,
                0,
                coalesce(StockActual.existencia, 0) + v_cantidad_movimiento,
                v_cantidad_movimiento,
                Documento.id_doc_compra_estatus,
                Documento.id_fin_moneda,
                coalesce(Registro.tc, 0),
                coalesce(Registro.costo_ml, 0),
                coalesce(Registro.costo_me, 0),
                Movimiento.ctrl_serie,
                Movimiento.ctrl_pedimento,
                Movimiento.ctrl_lote,
                Movimiento.ctrl_fecha_fabricacion,
                Movimiento.ctrl_fecha_caducidad,
                Movimiento.ctrl_fecha_pedimento
            );
        END LOOP;
    END LOOP;

    RETURN p_id_doc_compra_encabezado;
END;
$$;