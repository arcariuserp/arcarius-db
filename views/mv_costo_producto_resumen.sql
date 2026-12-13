-- Tabla: rpt_tablero_detalle_filtro
-- Módulo: Dashboard dinámico
-- Propósito: Vista materializada que resume el costo de los productos, incluyendo el último costo, el costo anterior, la variación y estadísticas de compras en los últimos 90 días y 12 meses.
-- Estado: ACTIVA.


create materialized view compra.mv_costo_producto_resumen as
WITH movimientos_compra AS (
         SELECT inv_producto.id AS id_inv_producto,
            inv_producto_codigo.codigo,
            inv_producto.descripcion,
            inv_catalogo.id AS id_inv_producto_clasificacion,
            inv_catalogo.descripcion AS clasificacion,
            inv_producto.id_producto_unidad_equivale_detalle_producto AS id_inv_unidad_medida,
            producto_unidad_equivale_detalle.descripcion AS unidad,
            doc_compra_encabezado.id AS id_doc_compra,
            doc_compra_detalle.id AS id_doc_compra_detalle,
            doc_compra_encabezado.fecha::date AS fecha,
            doc_compra_encabezado.id_proveedor,
            TRIM(BOTH FROM (((proveedor.nombre::text || ' '::text) || proveedor.paterno::text) || ' '::text) || proveedor.materno::text) AS proveedor,
            doc_compra_detalle.cantidad,
            doc_compra_detalle.precio AS costo_unitario,
            doc_compra_detalle.importe,
            doc_compra_encabezado.id_fin_moneda,
            fin_moneda.simbolo2 AS moneda,
            doc_compra_encabezado.tc_general AS tipo_cambio,
            round(doc_compra_detalle.precio * COALESCE(doc_compra_encabezado.tc_general, 1::numeric), 6) AS costo_unitario_ml,
            round(doc_compra_detalle.importe * COALESCE(doc_compra_encabezado.tc_general, 1::numeric), 6) AS importe_ml
           FROM doc_compra_encabezado
             JOIN doc_compra_detalle ON doc_compra_detalle.id_doc_compra_encabezado = doc_compra_encabezado.id
             JOIN inv_producto ON inv_producto.id = doc_compra_detalle.id_inv_producto
             LEFT JOIN inv_producto_catalogo ON inv_producto_catalogo.id_inv_producto = inv_producto.id
             LEFT JOIN inv_catalogo ON inv_catalogo.id = inv_producto_catalogo.id_inv_catalogo
             JOIN producto_unidad_equivale_detalle ON producto_unidad_equivale_detalle.id = inv_producto.id_producto_unidad_equivale_detalle_producto
             LEFT JOIN proveedor ON proveedor.id = doc_compra_encabezado.id_proveedor
             LEFT JOIN fin_moneda ON fin_moneda.id = doc_compra_encabezado.id_fin_moneda
             JOIN inv_producto_codigo ON inv_producto_codigo.id_inv_producto = inv_producto.id
          WHERE (doc_compra_encabezado.id_doc_estatus = ANY (ARRAY[2::bigint, 5::bigint])) AND doc_compra_encabezado.id_doc_tipo = 1008 AND COALESCE(doc_compra_detalle.cantidad, 0::numeric) > 0::numeric AND COALESCE(doc_compra_detalle.precio, 0::numeric) > 0::numeric
        ), ultimo_movimiento AS (
         SELECT DISTINCT ON (movimientos_compra.id_inv_producto) movimientos_compra.id_inv_producto,
            movimientos_compra.id_doc_compra AS id_ultimo_doc_compra,
            movimientos_compra.id_doc_compra_detalle AS id_ultimo_doc_compra_detalle,
            movimientos_compra.fecha AS fecha_ultima_compra,
            movimientos_compra.id_proveedor AS id_ultimo_proveedor,
            movimientos_compra.proveedor AS ultimo_proveedor,
            movimientos_compra.cantidad AS cantidad_ultima_compra,
            movimientos_compra.costo_unitario AS ultimo_costo,
            movimientos_compra.costo_unitario_ml AS ultimo_costo_ml,
            movimientos_compra.id_fin_moneda AS id_moneda_ultimo_costo,
            movimientos_compra.moneda AS moneda_ultimo_costo,
            movimientos_compra.tipo_cambio AS tipo_cambio_ultimo_costo
           FROM movimientos_compra
          ORDER BY movimientos_compra.id_inv_producto, movimientos_compra.fecha DESC, movimientos_compra.id_doc_compra_detalle DESC
        ), movimiento_anterior AS (
         SELECT datos.id_inv_producto,
            datos.fecha AS fecha_compra_anterior,
            datos.costo_unitario AS costo_anterior,
            datos.costo_unitario_ml AS costo_anterior_ml
           FROM ( SELECT movimientos_compra.id_inv_producto,
                    movimientos_compra.fecha,
                    movimientos_compra.costo_unitario,
                    movimientos_compra.costo_unitario_ml,
                    row_number() OVER (PARTITION BY movimientos_compra.id_inv_producto ORDER BY movimientos_compra.fecha DESC, movimientos_compra.id_doc_compra_detalle DESC) AS numero_movimiento
                   FROM movimientos_compra) datos
          WHERE datos.numero_movimiento = 2
        ), estadistica_90_dias AS (
         SELECT movimientos_compra.id_inv_producto,
            count(*) AS compras_90_dias,
            count(DISTINCT movimientos_compra.id_proveedor) AS proveedores_90_dias,
            sum(movimientos_compra.cantidad) AS cantidad_90_dias,
            sum(movimientos_compra.importe_ml) AS importe_90_dias_ml,
            sum(movimientos_compra.cantidad * movimientos_compra.costo_unitario_ml) / NULLIF(sum(movimientos_compra.cantidad), 0::numeric) AS costo_promedio_90_dias_ml,
            min(movimientos_compra.costo_unitario_ml) AS costo_minimo_90_dias_ml,
            max(movimientos_compra.costo_unitario_ml) AS costo_maximo_90_dias_ml
           FROM movimientos_compra
          WHERE movimientos_compra.fecha >= (CURRENT_DATE - '90 days'::interval)
          GROUP BY movimientos_compra.id_inv_producto
        ), estadistica_12_meses AS (
         SELECT movimientos_compra.id_inv_producto,
            count(*) AS compras_12_meses,
            count(DISTINCT movimientos_compra.id_proveedor) AS proveedores_12_meses,
            sum(movimientos_compra.cantidad) AS cantidad_12_meses,
            sum(movimientos_compra.importe_ml) AS importe_12_meses_ml,
            sum(movimientos_compra.cantidad * movimientos_compra.costo_unitario_ml) / NULLIF(sum(movimientos_compra.cantidad), 0::numeric) AS costo_promedio_12_meses_ml,
            min(movimientos_compra.costo_unitario_ml) AS costo_minimo_12_meses_ml,
            max(movimientos_compra.costo_unitario_ml) AS costo_maximo_12_meses_ml
           FROM movimientos_compra
          WHERE movimientos_compra.fecha >= (CURRENT_DATE - '1 year'::interval)
          GROUP BY movimientos_compra.id_inv_producto
        ), productos AS (
         SELECT DISTINCT movimientos_compra.id_inv_producto,
            movimientos_compra.codigo,
            movimientos_compra.descripcion,
            movimientos_compra.id_inv_producto_clasificacion,
            movimientos_compra.clasificacion,
            movimientos_compra.id_inv_unidad_medida,
            movimientos_compra.unidad
           FROM movimientos_compra
        )
 SELECT productos.id_inv_producto,
    productos.codigo,
    productos.descripcion,
    productos.id_inv_producto_clasificacion,
    productos.clasificacion,
    productos.id_inv_unidad_medida,
    productos.unidad,
    ultimo_movimiento.id_ultimo_doc_compra,
    ultimo_movimiento.id_ultimo_doc_compra_detalle,
    ultimo_movimiento.fecha_ultima_compra,
    CURRENT_DATE - ultimo_movimiento.fecha_ultima_compra AS dias_desde_ultima_compra,
    ultimo_movimiento.id_ultimo_proveedor,
    ultimo_movimiento.ultimo_proveedor,
    ultimo_movimiento.cantidad_ultima_compra,
    ultimo_movimiento.ultimo_costo,
    ultimo_movimiento.ultimo_costo_ml,
    ultimo_movimiento.id_moneda_ultimo_costo,
    ultimo_movimiento.moneda_ultimo_costo,
    ultimo_movimiento.tipo_cambio_ultimo_costo,
    movimiento_anterior.fecha_compra_anterior,
    movimiento_anterior.costo_anterior,
    movimiento_anterior.costo_anterior_ml,
    ultimo_movimiento.ultimo_costo_ml - movimiento_anterior.costo_anterior_ml AS variacion_costo_ml,
        CASE
            WHEN movimiento_anterior.costo_anterior_ml > 0::numeric THEN round((ultimo_movimiento.ultimo_costo_ml - movimiento_anterior.costo_anterior_ml) / movimiento_anterior.costo_anterior_ml * 100::numeric, 4)
            ELSE NULL::numeric
        END AS variacion_costo_porcentaje,
    estadistica_90_dias.compras_90_dias,
    estadistica_90_dias.proveedores_90_dias,
    estadistica_90_dias.cantidad_90_dias,
    estadistica_90_dias.importe_90_dias_ml,
    estadistica_90_dias.costo_promedio_90_dias_ml,
    estadistica_90_dias.costo_minimo_90_dias_ml,
    estadistica_90_dias.costo_maximo_90_dias_ml,
    estadistica_12_meses.compras_12_meses,
    estadistica_12_meses.proveedores_12_meses,
    estadistica_12_meses.cantidad_12_meses,
    estadistica_12_meses.importe_12_meses_ml,
    estadistica_12_meses.costo_promedio_12_meses_ml,
    estadistica_12_meses.costo_minimo_12_meses_ml,
    estadistica_12_meses.costo_maximo_12_meses_ml,
        CASE
            WHEN ultimo_movimiento.fecha_ultima_compra IS NULL THEN 'SIN_COMPRA'::text
            WHEN (CURRENT_DATE - ultimo_movimiento.fecha_ultima_compra) > 180 THEN 'DESACTUALIZADO'::text
            WHEN (CURRENT_DATE - ultimo_movimiento.fecha_ultima_compra) > 90 THEN 'REVISAR'::text
            WHEN abs(COALESCE((ultimo_movimiento.ultimo_costo_ml - movimiento_anterior.costo_anterior_ml) / NULLIF(movimiento_anterior.costo_anterior_ml, 0::numeric) * 100::numeric, 0::numeric)) >= 15::numeric THEN 'VARIACION_ALTA'::text
            ELSE 'VIGENTE'::text
        END AS estatus_costo,
    now() AS fecha_actualizacion
   FROM productos
     JOIN ultimo_movimiento ON ultimo_movimiento.id_inv_producto = productos.id_inv_producto
     LEFT JOIN movimiento_anterior ON movimiento_anterior.id_inv_producto = productos.id_inv_producto
     LEFT JOIN estadistica_90_dias ON estadistica_90_dias.id_inv_producto = productos.id_inv_producto
     LEFT JOIN estadistica_12_meses ON estadistica_12_meses.id_inv_producto = productos.id_inv_producto;