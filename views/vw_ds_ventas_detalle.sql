-- Esquema: tablero.vw_ds_ventas_detalle
-- Módulo: Dashboard dinámico
-- Propósito: Proporciona información detallada de las ventas para su consulta y análisis en los tableros dinámicos.
-- Estado: ACTIVA.

create view tablero.vw_ds_ventas_detalle(tipo, cliente, fecha, folio, producto, cantidad, precio, importe, codigo, observaciones, unidad, descuento, fecha_entrega, dias, tc_general, moneda, proyecto) as
	SELECT doc_tipo.descripcion AS tipo,
    btrim(concat_ws(' '::text, cliente.nombre, cliente.paterno, cliente.materno)) AS cliente,
    doc_venta_encabezado.fecha::date AS fecha,
    doc_tipo.prefijo::text || lpad(doc_venta_encabezado.folio::text, 7, '0'::text) AS folio,
    inv_producto.descripcion AS producto,
    doc_venta_detalle.cantidad,
    doc_venta_detalle.precio,
    doc_venta_detalle.importe,
    doc_venta_detalle.codigo,
    doc_venta_detalle.observaciones,
    producto_unidad_equivale_detalle.descripcion AS unidad,
    doc_venta_detalle.descuento,
    doc_venta_encabezado.fecha_entrega,
    doc_venta_encabezado.dias,
    doc_venta_encabezado.tc_general,
    fin_moneda.simbolo2 AS moneda,
        CASE
            WHEN crm_proyecto.id IS NULL THEN 'Sin proyecto'::text
            ELSE (('['::text || crm_proyecto.codigo::text) || '] '::text) || crm_proyecto.descripcion::text
        END AS proyecto
   FROM doc_venta_encabezado
     JOIN doc_tipo ON doc_tipo.id = doc_venta_encabezado.id_doc_tipo
     JOIN doc_venta_detalle ON doc_venta_detalle.id_doc_venta_encabezado = doc_venta_encabezado.id
     JOIN inv_producto ON inv_producto.id = doc_venta_detalle.id_inv_producto
     JOIN cliente ON cliente.id = doc_venta_encabezado.id_cliente
     LEFT JOIN fin_moneda ON fin_moneda.id = doc_venta_encabezado.id_fin_moneda
     LEFT JOIN producto_unidad_equivale_detalle ON producto_unidad_equivale_detalle.id = inv_producto.id_producto_unidad_equivale_detalle_producto
     LEFT JOIN crm_proyecto ON crm_proyecto.id = doc_venta_encabezado.id_crm_proyecto
  WHERE doc_venta_encabezado.id_doc_estatus <> ALL (ARRAY[1::bigint, 3::bigint, 29::bigint, 39::bigint]);

alter table tablero.vw_ds_ventas_detalle owner to "SuperUser";

