-- Esquema: tablero.vw_ds_gastos_detalle
-- Módulo: Dashboard dinámico
-- Propósito: Proporciona información detallada de los gastos, contemplando el prorrateo de importes e impuestos por proyecto, así como su distribución por centro de costo, para su consulta y análisis en los tableros dinámicos.
-- Estado: ACTIVA.

create view tablero.vw_ds_gastos_detalle(fecha, folio, descripcion, concepto, proveedor, proyecto, observaciones, centrocosto, subtotal, impuestos, total) as
	WITH impuestos(id_con_gasto_detalle, impuesto_total) AS (
         SELECT con_gasto_detalle_impuesto.id_con_gasto_detalle,
            sum(COALESCE(con_gasto_detalle_impuesto.importe, 0::numeric)) AS sum
           FROM con_gasto_detalle_impuesto
          GROUP BY con_gasto_detalle_impuesto.id_con_gasto_detalle
        ), gastos(fecha, folio, descripcion, concepto, proveedor, proyecto, observaciones, centrocosto, subtotal, impuestos) AS (
         SELECT con_gasto_encabezado.fecha,
            lpad(con_gasto_encabezado.id::text, 7, '0'::text) AS lpad,
            con_gasto_encabezado.descripcion,
            COALESCE(NULLIF(TRIM(BOTH FROM con_gasto_catalogo.descripcion::text), ''::text), 'SIN CONCEPTO'::text) AS "coalesce",
            TRIM(BOTH FROM (COALESCE(proveedor.nombre::text, ''::text) || ' '::text) || COALESCE(proveedor.paterno::text, ''::text)) AS btrim,
                CASE
                    WHEN crm_proyecto.id IS NULL THEN 'Sin proyecto'::text
                    ELSE (('['::text || COALESCE(crm_proyecto.codigo::text, ''::text)) || '] '::text) || COALESCE(crm_proyecto.descripcion::text, ''::text)
                END AS "case",
            COALESCE(con_gasto_detalle_proyecto.observaciones, ''::character varying) AS "coalesce",
            COALESCE(cc_lista.descripcion, 'Sin Centro Costo'::character varying) AS "coalesce",
                CASE
                    WHEN con_gasto_detalle_proyecto.id_con_gasto_detalle IS NULL THEN COALESCE(con_gasto_detalle.importe, 0::numeric)
                    ELSE COALESCE(con_gasto_detalle_proyecto.importe, 0::numeric)
                END AS "coalesce",
                CASE
                    WHEN con_gasto_detalle_proyecto.id_con_gasto_detalle IS NULL THEN COALESCE(impuestos.impuesto_total, 0::numeric)
                    ELSE COALESCE(COALESCE(con_gasto_detalle_proyecto.importe, 0::numeric) / NULLIF(con_gasto_detalle.importe, 0::numeric) * COALESCE(impuestos.impuesto_total, 0::numeric), 0::numeric)
                END AS "coalesce"
           FROM con_gasto_encabezado
             JOIN con_gasto_detalle ON con_gasto_detalle.id_con_gasto_encabezado = con_gasto_encabezado.id
             JOIN proveedor ON proveedor.id = con_gasto_detalle.id_proveedor
             JOIN con_gasto_catalogo ON con_gasto_catalogo.id = con_gasto_detalle.id_con_gasto_catalogo
             LEFT JOIN cc_lista ON cc_lista.id = con_gasto_detalle.id_cc_lista
             LEFT JOIN con_gasto_detalle_proyecto ON con_gasto_detalle_proyecto.id_con_gasto_detalle = con_gasto_detalle.id
             LEFT JOIN crm_proyecto ON crm_proyecto.id = con_gasto_detalle_proyecto.id_crm_proyecto
             LEFT JOIN impuestos ON impuestos.id_con_gasto_detalle = con_gasto_detalle.id
          WHERE con_gasto_encabezado.id_doc_estatus <> ALL (ARRAY[1::bigint, 3::bigint, 29::bigint, 39::bigint])
        )
 SELECT fecha,
    folio,
    descripcion,
    concepto,
    proveedor,
    proyecto,
    observaciones,
    centrocosto,
    subtotal,
    impuestos,
    COALESCE(subtotal, 0::numeric) + COALESCE(impuestos, 0::numeric) AS total
   FROM gastos;

alter table tablero.vw_ds_gastos_detalle owner to "SuperUser";

