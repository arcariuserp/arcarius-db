-- Consulta: Ventas mensuales por año
-- Módulo: Dashboard de ventas
-- Parámetros esperados:
--   :fecha_desde date
--   :fecha_hasta date
--   :anios integer[]
-- Salida:
--   serie, descripcion, valor
-- Nota: adaptar nombres de columnas y función de total al esquema real.

select
    extract(year from venta.fecha)::integer::varchar as serie,
    to_char(venta.fecha, 'YYYY-MM') as descripcion,
    sum(venta.total) as valor
from doc_venta_encabezado venta
where venta.fecha::date between :fecha_desde and :fecha_hasta
  and extract(year from venta.fecha)::integer = any(:anios)
group by
    extract(year from venta.fecha),
    to_char(venta.fecha, 'YYYY-MM')
order by
    serie,
    descripcion;
