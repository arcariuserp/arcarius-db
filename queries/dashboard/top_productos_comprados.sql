-- Consulta: Top de productos comprados
-- Módulo: Dashboard de compras
-- Parámetros esperados:
--   :fecha_desde date
--   :fecha_hasta date
--   :limite integer
-- Salida:
--   descripcion, valor
-- Estado: PLANTILLA. Requiere adaptar nombres reales de columnas.

select
    producto.descripcion,
    sum(detalle.cantidad) as valor
from doc_compra_encabezado compra
join doc_compra_detalle detalle
  on detalle.id_doc_compra_encabezado = compra.id
join inv_producto producto
  on producto.id = detalle.id_inv_producto
where compra.fecha::date between :fecha_desde and :fecha_hasta
group by producto.id, producto.descripcion
order by valor desc
limit :limite;
