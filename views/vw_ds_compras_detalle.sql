-- Esquema: tablero.vw_ds_compras_detalle
-- Módulo: Dashboard dinámico
-- Propósito: Proporciona información detallada de las compras para su consulta y análisis en los tableros dinámicos.
-- Estado: ACTIVA.

create view tablero.vw_ds_compras_detalle(tipo, proveedor, fecha, folio, producto, cantidad, precio, importe, codigo, observaciones, unidad, descuento, fecha_entrega, dias, tc_general, moneda, proyecto) as
	SELECT doc_tipo.descripcion AS tipo,
    btrim(concat_ws(' '::text, proveedor.nombre, proveedor.paterno, proveedor.materno)) AS proveedor,
    doc_compra_encabezado.fecha::date AS fecha,
    doc_tipo.prefijo::text || lpad(doc_compra_encabezado.folio::text, 7, '0'::text) AS folio,
    inv_producto.descripcion AS producto,
    doc_compra_detalle.cantidad,
    doc_compra_detalle.precio,
    doc_compra_detalle.importe,
    doc_compra_detalle.codigo,
    doc_compra_detalle.observaciones,
    producto_unidad_equivale_detalle.descripcion AS unidad,
    doc_compra_detalle.descuento,
    doc_compra_encabezado.fecha_entrega,
    doc_compra_encabezado.dias,
    doc_compra_encabezado.tc_general,
    fin_moneda.simbolo2 AS moneda,
        CASE
            WHEN crm_proyecto.id IS NULL THEN 'Sin proyecto'::text
            ELSE (('['::text || crm_proyecto.codigo::text) || '] '::text) || crm_proyecto.descripcion::text
        END AS proyecto
   FROM doc_compra_encabezado
     JOIN doc_tipo ON doc_tipo.id = doc_compra_encabezado.id_doc_tipo
     JOIN doc_compra_detalle ON doc_compra_detalle.id_doc_compra_encabezado = doc_compra_encabezado.id
     JOIN inv_producto ON inv_producto.id = doc_compra_detalle.id_inv_producto
     JOIN proveedor ON proveedor.id = doc_compra_encabezado.id_proveedor
     LEFT JOIN fin_moneda ON fin_moneda.id = doc_compra_encabezado.id_fin_moneda
     LEFT JOIN producto_unidad_equivale_detalle ON producto_unidad_equivale_detalle.id = inv_producto.id_producto_unidad_equivale_detalle_producto
     LEFT JOIN crm_proyecto ON crm_proyecto.id = doc_compra_encabezado.id_crm_proyecto
  WHERE doc_compra_encabezado.id_doc_estatus <> ALL (ARRAY[1::bigint, 3::bigint, 29::bigint, 39::bigint]);

alter table tablero.vw_ds_compras_detalle owner to "SuperUser";
