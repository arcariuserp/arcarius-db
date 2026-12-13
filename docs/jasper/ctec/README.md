# CTEC — reporte Jasper de propuesta técnica

El archivo `CTEC_PROPUESTA_TECNICA_EJEMPLO.jrxml` es una plantilla autocontenida para las primeras pruebas del flujo de cotizaciones técnicas. No usa subreportes ni rutas del servidor y es compatible con el diseñador JasperReports 6.7.0 de TIBCO Jaspersoft Studio Professional 7.2.0 y con JasperReports 6.21.4 del servicio.

## Estructura del reporte

1. Encabezado corporativo con logotipo, empresa, título, folio y revisión.
2. Identificación del cliente, fecha del documento y vigencia.
3. Tabla de partidas incluidas en la propuesta con descripción técnica, especificaciones, cantidad, precio e importe.
4. Resumen financiero tomado del documento de venta, sin duplicar importes en las tablas CTEC.
5. Secciones configurables de la plantilla, interpretadas como HTML básico.
6. Imágenes JPG/PNG impresas en contexto después de su sección o partida, conservando proporción y mostrando un pie de imagen.
7. Condiciones de pago, anexos no imprimibles y observaciones.
8. Pie de página con número de página e identificador parcial de integridad SHA-256.

## Parámetros entregados por la API

| Parámetro | Tipo | Uso |
| --- | --- | --- |
| `_ID` | `java.lang.Long` | `doc_venta_encabezado.id` |
| `_REVISION` | `java.lang.Integer` | Número de revisión |
| `_REVISION_TEXTO` | `java.lang.String` | Revisión con formato para impresión |
| `_ID_VERSION` | `java.lang.Long` | ID de la versión emitida; cero en vista previa |
| `_LOGO` | `java.io.InputStream` | Logotipo de la empresa |
| `_EMPRESA` | `java.lang.String` | Nombre de la empresa |
| `REPORT_LOCALE` | Jasper integrado | Región configurada para el usuario/empresa |
| `REPORT_CONNECTION` | Jasper integrado | Conexión PostgreSQL de la misma transacción |

La API convierte automáticamente los parámetros numéricos al tipo declarado en cada JRXML. Para este reporte se usan `Long` en los identificadores `bigint`.

## Vista previa e inmutabilidad

- Con `_ID_VERSION = 0`, la consulta obtiene un snapshot temporal con `ventas.ctec_doc_venta_propuesta_snapshot(_ID)` y marca el PDF como **Vista previa**.
- Con `_ID_VERSION > 0`, la consulta usa exclusivamente `doc_venta_propuesta_version.snapshot` y muestra el hash de la revisión.
- El PDF emitido se almacena en `doc_venta_propuesta_archivo` con tipo `PDF_EMITIDO`; las descargas posteriores recuperan ese mismo archivo y no vuelven a generarlo.

## Consideraciones de diseño para producción

- Conservar A4, márgenes mínimos de 30–36 puntos y tipografía disponible en TomEE.
- Limitar el HTML a etiquetas compatibles con Jasper: `p`, `br`, `b`, `i`, `u`, listas y formato sencillo.
- No colocar datos comerciales fijos en el JRXML; deben provenir del documento, snapshot o parámetros de empresa.
- Usar el snapshot para cualquier revisión formal y el PDF almacenado como original de consulta.
- Comprimir imágenes pesadas antes de incorporarlas. El reporte imprime JPG y PNG; los demás formatos permanecen como anexos.
- El JRXML verifica el identificador y hash del archivo antes de leer los bytes guardados en `doc_venta_propuesta_archivo`.
- Para diseños por cliente se puede duplicar el JRXML y asociar otro `id_rpt_encabezado` a la plantilla, sin cambiar la API.

## Instalación de prueba

Ejecute primero `V20260823_06__ctec_imagenes_por_seccion.sql` y después `CTEC_REPORT_01__registrar_reporte_ejemplo.sql` desde `migrations`. El segundo script registra o actualiza el JRXML y enlaza la plantilla `CTEC_PRUEBA`. Después, abra una propuesta creada con esa plantilla y use **Vista previa** antes de emitir una revisión formal.
