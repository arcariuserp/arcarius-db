# MÓDULO VENTAS — ARCARIUS ERP V1.0
Estado: CANDIDATO DOCUMENTAL. MASTER PostgreSQL 16.15; sin prueba funcional en instalaciones de clientes.
Complementa al Prompt Maestro v2.14 y al controlador vigente. No los sustituye ni autoriza cambios.

## 1. Activación y seguridad
Activar ante cotizaciones, pedidos, remisiones, facturas, devoluciones, NC, cobros, clientes, crédito, precios, CFDI, estatus y relaciones de ventas. Coordinar Compras, Finanzas, Inventarios, Contabilidad, Reportes, TPV y módulos especializados cuando proceda.
Consultar primero el índice por síntomas y las reglas verificadas; consultar las fichas y el diccionario sólo cuando sean pertinentes. No asumir equivalencia entre MASTER y cliente. Identificar base y empresa (nombre/identificador verificado independientemente), tipo, prefijo y folio; detener ante coincidencias ambiguas. No mezclar empresas.
Consolidar CTE, JOIN, UNION ALL y JSONB en una tabla; localizar IDs dentro de la misma sentencia. No ejecutar funciones de negocio para diagnóstico sin revisar cuerpo, dependencias y efectos. No modificar rutinas ni triggers desde Soporte. No extraer datos personales, XML, certificados, claves, credenciales, tokens ni archivos si no son indispensables y autorizados. Metadatos de columnas sensibles no autorizan leer sus valores. No usar SELECT *.
La documentación de comportamiento distingue revisión directa de código de detección léxica; ninguna ficha autoriza ejecución. Cualquier corrección de datos exige procedimiento vigente, respaldo, autorización, transacción y decisión humana de COMMIT.

## 2. Fuentes y alcance
- S1: Texto pegado(20261211-044039).txt — catálogo estructural MASTER (12,170 registros).
- S2: Texto pegado(20261211-044133).txt — mapa funcional (773 registros).
- S3: Texto pegado(20261211-052156).txt — extracción principal, 220 firmas y 39 triggers.
- S4: Texto pegado(20261211-052305).txt — 37 firmas de 25 nombres, 1 trigger, 0 nombres faltantes.
Los 257 MD5 se recalcularon sobre las definiciones UTF-8 y coinciden; 257 claves únicas esquema/nombre/argumentos. 40 triggers recuperados. Los números de fila de S3/S4 incluyen encabezado TSV.
No se reproduce el cuerpo íntegro. Conservar exportaciones originales en repositorio restringido. La detección automática de referencias, escrituras y condiciones usa patrones léxicos, no resolución SQL ni auditoría de todas las ramas. No garantiza encontrar llamadas dinámicas, efectos de triggers, procedimientos indirectos ni todos los objetos. Las fichas no revisadas manualmente se etiquetan como perfil léxico. 

## 3. Mapa documental (S2)
ID | Tipo | Prefijo literal MASTER | Módulo
---|---|---|---
1015 | Pedido Venta | `VP-` | 18
1016 | Entrega Venta | `VE-` | 18
1017 | Factura Venta | `F` | 18
1018 | Devolucion Venta | `VD-` | 18
1019 | Nota Credito Venta | `B` | 18
1026 | Cobro Cliente | `B` | 11
1032 | Cotizacion | `VC` | 18
1041 | Remision Venta | `VR-` | 18
1047 | Cargo Hospitalario | `HCH-` | 18
1103 | Pedido Venta Web | `VPW-` | 18
1104 | Membresia | `ME-` | 18
1108 | Ticket Venta | `VT-` | 18
1118 | Membresia Reservas | `MR-` | 18
1119 | Membresia Division | `MD-` | 18
1128 | Traslado | `TR-` | 18

Confirmar doc_tipo.prefijo literal; MASTER registra F y VC sin guion. No inventar prefijos a partir del folio mostrado. El módulo documental 18 no equivale al identificador 2 del catálogo MODULO.

### Estatus de referencia (S2)
- 1: EDICION
- 2: APLICADA
- 3: CANCELADA
- 4: CONVERTIDA
- 5: PAGADA
- 6: DIVIDIDO
- 7: INICIADO
- 8: TERMINADO
- 9: PRODUCTO TERMINADO
- 10: LIBERADA
- 11: PAGADA PARCIAL
- 12: PRE-CANCELADO
- 13: APROBADO
- 14: ENTREGADO
- 15: CANCELADO
- 16: DEVUELTO
- 17: CONFIRMADO
- 18: CONCILIADO
- 19: APLICADO
- 20: REVISADO
- 21: AUTORIZADO
- 22: SOLICITADO
- 23: ABIERTO
- 24: CERRADO
- 25: SUSPENDIDO
- 26: IMPORTADO
- 27: AUTORIZA PAGO
- 28: RECIBIDO
- 29: RECHAZAR
- 30: SALDOS
- 31: ESPERA RESPUESTA
- 32: PROCESADO
- 33: PAGADA MANUAL
- 34: ESCALADO
- 35: GENERADO
- 36: EN REVISION
- 37: AUTORIZADO
- 38: PROCESADO
- 39: RECHAZADO
- 40: EN ESPERA
- 41: AGRUPADO
- 42: DISTRIBUIDO
- 43: SOLUCIONADA
- 44: VERIFICADO
- 45: ENVIADO
- 46: EN STOCK
- 47: GANADO
- 48: DISPONIBLE
- 49: POR HACER
- 50: COTIZADO
- 51: SUBCONTRATADO
- 52: NOTIFICADO
- 53: SERVICIO ACEPTADO
- 54: ACTIVADO
- 55: DESACTIVADO
- 56: EN DESARROLLO

## 4. Reglas de negocio comprobadas por revisión directa de código
### 4.1 Conversión / remisión parcial
S3 fila 181, venta.set_convierte(bigint,bigint,bigint).
- Distingue módulo destino 18 (venta) y 22 (compra). CFG 14 controla partidas aceptadas, CFG 17 vendedor/usuario, CFG 204 se consulta en rama compras.
- Crea encabezado y partidas; conserva referencias, crea doc_venta_detalle_relacion y doc_relacion; copia impuestos, ingredientes y propiedades según ramas. No asumir que todas las versiones usan sólo id_doc_venta_referencia.
- Para calcular CantidadEntregada suma doc_venta_detalle.cantidad de destinos unidos a doc_venta_detalle_relacion por origen/destino, excluyendo estatus 1,3,29. Aunque el comentario menciona tipo destino, la suma observada NO filtra id_doc_tipo. Separar suma conforme al código de remisiones válidas y de otros destinos; no duplicar por JOIN.
- Si destino 1041, omite partidas cuyo pendiente <=0; inserta LEAST(existencia, cantidad original - cantidad entregada) si >0. Acumula v_cantidad_total (int); potencial pérdida por conversión de fracciones, verificar. Si total=0 lanza E0005. Inserta estatus automático configurado en doc_tipo.id_doc_estatus2 para remisión. Inserción de CONVERTIDA del origen en rama venta está comentada; rama compra sí registra 4.
- Escribe encabezados/detalles de venta o compra, relaciones, consecutivos y estatus. No invocar para investigar. Investigar también reglas de configuración y funciones por estatus. Una orden puede estar parcialmente convertida sin que ello sea un defecto.
### 4.2 Totales, impuestos y descuentos
S3 filas 55–56, 94,96–99,104.
- Bruto: sp_doc_venta_encabezado_select_importe suma COALESCE(cantidad*precio,0).
- Descuento por partida: sp_doc_venta_encabezado_select_descuento_detalle_2 suma cantidad*precio*descuento/100, COALESCE final 0.
- Subtotal: round(bruto,2) - round(descuento por partida,2) - sp_doc_venta_encabezado_select_subtotal_anticipo; COALESCE de subtotal antes de restar anticipo. La función de anticipo agrupa por descuento de encabezado anticipo, suma importe menos descuento general y redondea; vigilar múltiples grupos y cardinalidad. No sumar de nuevo descuentos de encabezado sin comprobar ruta específica.
- Impuesto de un argumento: sólo partidas con id_doc_venta_detalle_agrupa IS NULL, separa traslados y retenciones. Para cada grupo suma importes redondeados 6 (retenciones con signo negativo), resta descuentos generales redondeados 6 y redondea cada grupo a 2; devuelve suma. La versión de dos argumentos filtra id_doc_impuesto, redondea suma firmada menos descuentos a 2 y no contiene el mismo filtro de agrupación. No son intercambiables.
- Total sp_doc_venta_encabezado_total_select = round(subtotal,2) + round(impuesto neto,2), COALESCE final 0. Extras son otra función. No confundir total de UI con XML, reporte o total en moneda local; rastrear función real.
- sp_doc_venta_encabezado_select_descuento(bigint) calcula TRUNC(sum(importe)*descuento encabezado/100,2), no es la fórmula de subtotal anterior. No aplicar dos veces.
### 4.3 Saldos, cobranza y NC
S3 filas 27–29,92; S3 fila 23 y S4 fila 40.
- sp_doc_venta_encabezado_saldo(id): total menos SUM(importe) de fin_movimiento_venta_referencia; no filtra estatus financiero explícitamente. Bloque NC comentado, variable inicial 0. No afirmar que todas las NC se omiten operativamente: pueden afectar por otras rutas.
- doc_venta_encabezado_saldo(id): total menos SUM(importe) con JOIN fin_movimiento_encabezado estatus 19. Variante (id,fecha) resta ABS(importe) y filtra fecha <= parámetro. Variante (id,fecha,id_movimiento) resta ABS(importe) con estatus 19 y ID movimiento menor que parámetro; no usa fecha en el filtro observado.
- Auxiliar fin_venta_auxiliar: trigger AFTER INSERT/UPDATE/DELETE en fin_movimiento_venta_referencia. INSERT calcula total menos suma de referencias y fecha de movimiento; UPDATE recalcula acumulado por ID referencia; DELETE elimina filas del auxiliar por ID movimiento y después usa ID literal 1813 en el recálculo.
- Hallazgo DEV-VTA-001: ID 1813 fijo en rama DELETE (S3 fila 23); potencial recálculo ajeno a la factura eliminada, contrastar firma, trigger y datos del cliente. No ejecutar DELETE para probar ni corregir función. Revisar todas las facturas vinculadas al movimiento y auxiliares por separado.
### 4.4 Estatus, folios, crédito y pólizas
S3 filas 16,20,21,24,30.
- _tr_doc_venta_encabezado permite continuar sin validación de crédito si doc_tipo.modificable, o nuevo estatus 3/5. En otras ramas calcula saldo de cliente en documentos tipo comprobante 3 y estatus de CFG 320; compara límite de crédito >0 contra documento actual + saldo restante. Analizar nulos y moneda antes de concluir.
- _tr_doc_venta_estatus_inserta valida tc_general=0, reglas de retención de autotransporte según validacion, RFC longitud 12 y clave SAT 7810%, repetición según doc_estatus_tipo, límite de autorización y mensajes. CFG 333 y estatus 5 controlan una rama de comisiones. Asigna folio con doc_tipo.id_doc_estatus2, actualiza encabezado y consecutivo de tipo; puede insertar auxiliar CxC, restituir estatus origen al cancelar, generar pólizas vía fi_co_poliza_venta y disparar SQL dinámico de doc_estatus.funcion/doc_estatus_tipo.funcion. Devolución tipo 1018 aplicada 2 puede asignar estatus 16 al origen.
- Hallazgo DEV-VTA-002: bloque EstatusOrigen de S3 fila 20 consulta doc_compra_encabezado para obtener id_doc_tipo con ID de encabezado venta; posible selección de configuración equivocada. Verificar versión y flujo antes de escalar.
- _tr_doc_venta_folio verifica coincidencia tipo anterior y folio nuevo, excepción E0004 si ID distinto. No cambiar consecutivos para eludir el bloqueo.
- co_poliza_venta y fi_co_poliza_venta no son equivalentes; rastrear firma efectiva, configuración de acción, póliza vinculada a estatus/encabezado, periodos y centros de costos. S4 sp_con_poliza_aplica(bigint) valida póliza, retorna -1 si periodo cerrado, invoca actualización de cargos/abonos y saldos iniciales, cambia estatus de póliza. sp_con_poliza_desaplica(bigint) lanza AR002 en periodo cerrado y revierte cargos/abonos. Nunca usar como prueba de lectura.
### 4.5 Inventario, existencias y controles
S3 fila 3, S4 filas 3–4.
- inventario.set_venta_disminuye: valida cantidad <=0 (E0005); configuración de estatus determina almacén salida y movimiento, E0021 si no existe almacén; procesa inventariables tipo 1 con equivalencia de unidad, propiedades y ubicación, luego preparados tipo 3 con componentes/ingredientes. Omite partidas cuya salida acumulada >= cantidad de detalle (comparar unidades); verifica controles y llama set_producto_disminuye.
- Sobrecargas de set_producto_disminuye: variante 11 parámetros sin ubicación compara existencia producto/almacén, variante 9 parámetros usa ubicación. Ambas consumen saldo positivo de inv_stock_auxiliar por ID ascendente (FIFO) e insertan movimientos; si control, vinculan doc_venta_detalle_propiedad; sin control excluyen serie, pedimento, lote y fecha caducidad no vacíos. Distinguir existencia total, saldo auxiliar elegible, reservas y equivalencias. No invocar para consultar existencia. Validar triggers de inventario en siguiente módulo; no están exhaustivamente recuperados aquí.
### 4.6 Precios, CFDI y campos
- S3 fila 19: _tr_doc_venta_encabezado_update modifica moneda/tc de partidas, transforma precio al cambiar moneda (101 tratado como MXN), recalcula importe y llama sp_doc_venta_detalle_ajusta por partida; rama hospitalaria 1047 al cambiar cliente recalcula conceptos/descuentos. No editar encabezado suponiendo que es una sola fila sin efectos.
- S3 fila 13: _tr_doc_venta_detalle_insert exige impuesto configurado en inv_impuesto_venta. S3 fila 17: extra_relacion exige UUID de documento; bloque de validación duplicidad está comentado. S3 fila 22: trigger UUID verifica duplicado. Validar reglas fiscales por fuente oficial vigente si la pregunta es normativa; el código no acredita cumplimiento fiscal.
- `doc_venta_encabezado.ordencompra` y `referencia` son distintos de `folio` y referencias internas. Para problemas de guardado comparar valor en encabezado antes/después, UI y función exacta; no corregir automáticamente. Para reportes revisar SQL/JRXML real, no deducir por título.

## 5. Índice de diagnóstico por síntoma
| Síntoma | Consultar primero | Evidencia de primera ronda |
|---|---|---|
| Pedido no convertido / remisión parcial | 4.1, set_convierte, doc_relacion, doc_venta_detalle_relacion | localizar folio + partidas, vínculos por encabezado y detalle, tipos/estatus destino, cantidad por ruta, historial y configuración |
| Pedido no guarda OC/Referencia | 4.6, doc_venta_encabezado, venta.get_venta_v11, funciones de encabezado | distinguir ordencompra/referencia/folio, historial, función UI, sin escribir |
| Total incorrecto / diferencia CFDI | 4.2, 4.6 | partidas y descuentos, agrupación, impuestos por retención, anticipos, total e identificación del reporte/XML sin extraer XML indiscriminadamente |
| Factura pagada con saldo | 4.3 | pagos por estatus, signo, relación, NC, auxiliar, función del reporte; separar cálculo contable y UI |
| No permite cancelar / cambiar estatus | 4.4 | configuración, historial, doc_relacion, pólizas, permisos y límites, funciones por estatus |
| No permite entregar / existencias | 4.1,4.5 | almacén/ubicación, equivalencia, controles y movimientos de stock por partida, reservas y estatus |
| Crédito excedido | 4.4 | cliente y límite, CFG 320, documentos elegibles y saldo por moneda, excluir documento actual según función |
| Folio duplicado | 4.4 | tipo/empresa y folio, consecutivo, estatus que asigna folio, no cambiar sin autorización |
| Precio/descuento inesperado | 4.2,4.6, S4 sp_precio_cliente | firma llamada, moneda, TC, lista, cliente/domicilio, cantidad y fórmula; no ejecutar _exec_formula |
| Propuestas CTEC | esquema ventas | verificar existencia y versión en cliente, separar de cotización estándar |
| Reporte de ventas | 4.2–4.4 y módulo Jasper cuando exista | filtro fecha/tipo/estatus/empresa, SQL real, granularidad por partida, evitar multiplicar importes |

## 6. Plantilla reutilizable: rastreo documental y partidas
SQL de referencia (no ejecutado; confirmar estructuras y parámetros en instalación). Parámetros de ejemplo deben reemplazarse: conexión real, empresa id y nombre fiscal verificado, prefijo literal de doc_tipo, folio numérico. Bloquear coincidencias múltiples; no divulgar datos de otras empresas. La consulta cubre relaciones directas y cantidades de la función de conversión, no determina por sí sola existencias ni recepción física.
```sql
WITH p AS (
 SELECT 'BASE_CONFIRMADA'::text AS base, 0::bigint AS empresa,
        'NOMBRE_EMPRESA_CONFIRMADO'::text AS nombre,
        'VP-'::text AS prefijo, 0::bigint AS folio
), control AS (
 SELECT current_database() AS base_actual,
        current_database()=p.base AND p.empresa>0 AND p.folio>0
        AND EXISTS(SELECT 1 FROM public.conf_empresa ce
                   WHERE ce.id=p.empresa AND ce.nombre=p.nombre) AS valido
 FROM p
), candidatos AS (
 SELECT e.id,e.folio,e.id_doc_tipo,e.id_doc_estatus,e.id_doc_venta_referencia,
        e.id_cliente,e.id_fin_moneda,e.tc_general,t.id_conf_empresa
 FROM public.doc_venta_encabezado e
 JOIN public.doc_tipo t ON t.id=e.id_doc_tipo
 CROSS JOIN p CROSS JOIN control c
 WHERE c.valido AND t.id_conf_empresa=p.empresa
   AND t.prefijo=p.prefijo AND e.folio=p.folio
), origen AS (
 SELECT * FROM candidatos WHERE (SELECT count(*) FROM candidatos)=1
), partidas AS (
 SELECT d.id,d.id_inv_producto,d.cantidad
 FROM public.doc_venta_detalle d JOIN origen o ON o.id=d.id_doc_venta_encabezado
), relaciones AS (
 SELECT DISTINCT d.id AS destino,r.id_doc_venta_detalle_origen AS origen,
        e.id AS documento,e.id_doc_tipo,e.id_doc_estatus,
        d.cantidad,t.id_conf_empresa
 FROM partidas x JOIN public.doc_venta_detalle_relacion r
 ON r.id_doc_venta_detalle_origen=x.id
 JOIN public.doc_venta_detalle d ON d.id=r.id_doc_venta_detalle_destino
 JOIN public.doc_venta_encabezado e ON e.id=d.id_doc_venta_encabezado
 LEFT JOIN public.doc_tipo t ON t.id=e.id_doc_tipo
), cantidades AS (
 SELECT x.id,x.id_inv_producto,x.cantidad AS solicitada,
 COALESCE(sum(r.cantidad) FILTER(WHERE r.id_doc_estatus NOT IN(1,3,29)),0) AS vinculada_segun_funcion,
 COALESCE(sum(r.cantidad) FILTER(WHERE r.id_doc_tipo=1041 AND r.id_doc_estatus NOT IN(1,3,29)),0) AS remisiones_tipo_master
 FROM partidas x LEFT JOIN relaciones r ON r.origen=x.id
 GROUP BY x.id,x.id_inv_producto,x.cantidad
), encabezados AS (
 SELECT DISTINCT e.id,e.folio,e.id_doc_tipo,e.id_doc_estatus,t.id_conf_empresa
 FROM origen o JOIN public.doc_relacion r ON r.id_doc_venta_encabezado_origen=o.id
 JOIN public.doc_venta_encabezado e ON e.id=r.id_doc_venta_encabezado_destino
 LEFT JOIN public.doc_tipo t ON t.id=e.id_doc_tipo
 UNION
 SELECT e.id,e.folio,e.id_doc_tipo,e.id_doc_estatus,t.id_conf_empresa
 FROM origen o JOIN public.doc_venta_encabezado e ON e.id_doc_venta_referencia=o.id
 LEFT JOIN public.doc_tipo t ON t.id=e.id_doc_tipo
), bloqueo AS (
 SELECT EXISTS(SELECT 1 FROM relaciones r CROSS JOIN p WHERE r.id_conf_empresa IS DISTINCT FROM p.empresa)
     OR EXISTS(SELECT 1 FROM encabezados e CROSS JOIN p WHERE e.id_conf_empresa IS DISTINCT FROM p.empresa) AS ajena
), salida AS (
 SELECT 1 AS orden,'CONTROL' AS bloque,jsonb_build_object(
 'base',c.base_actual,'identidad_confirmada',c.valido,
 'coincidencias',(SELECT count(*) FROM candidatos),'referencia_ajena',b.ajena) AS datos
 FROM control c CROSS JOIN bloqueo b
 UNION ALL SELECT 2,'ORIGEN',to_jsonb(o) FROM origen o CROSS JOIN bloqueo b WHERE NOT b.ajena
 UNION ALL SELECT 3,'PARTIDA',to_jsonb(q)||jsonb_build_object('pendiente_segun_funcion',q.solicitada-q.vinculada_segun_funcion)
 FROM cantidades q CROSS JOIN bloqueo b WHERE NOT b.ajena
 UNION ALL SELECT 4,'VINCULO_PARTIDA',to_jsonb(r) FROM relaciones r CROSS JOIN bloqueo b WHERE NOT b.ajena
 UNION ALL SELECT 5,'ENCABEZADO_DESTINO',to_jsonb(e) FROM encabezados e CROSS JOIN bloqueo b WHERE NOT b.ajena
 UNION ALL SELECT 6,'HISTORIAL',jsonb_build_object('id',h.id,'estatus',h.id_doc_estatus,'fecha',h.fecha)
 FROM origen o JOIN public.doc_venta_estatus h ON h.id_doc_venta_encabezado=o.id CROSS JOIN bloqueo b WHERE NOT b.ajena
)
SELECT bloque AS "BLOQUE",datos AS "RESULTADO" FROM salida ORDER BY orden,datos::text;
```
La clasificación remisiones usa 1041 de MASTER: confirmar tipo real antes de usar. La suma deduplicada es diagnóstico de cantidades; la función original suma sin DISTINCT, por lo que duplicidades de doc_venta_detalle_relacion pueden explicar discrepancias y deben evaluarse aparte. No se prueba equivalencia ni lógica completa de aplicación.

## 7. Diccionario estructural
Fuente S1. Tablas principales = prefijos doc_venta_, cliente_, cliente y esquemas venta/ventas. Complementarias = referencias léxicas de rutinas recuperadas más catálogos de control. No implica que todas sean necesarias en cada incidencia. Columnas: nombre:tipo; ! obligatoria; D default. Incluye FK/PK/UNIQUE/CHECK según inventario; índices por nombre/columnas. No contiene datos operativos.

### 7.1 Principales (145)
#### public.cliente (S1 fila 229)
Columnas: id:bigint!; nombre:character varying!; paterno:character varying; materno:character varying; calle:character varying; colonia:character varying; num_ext:character varying; num_int:character varying; tipo:integer; correo:character varying; tel_fax:character varying; tel_oficina:character varying; tel_movil:character varying; contacto1:character varying; contacto2:character varying; cp:bigint; rfc:character varying! D; estatus:bigint!; id_con_catalogo:bigint! D; id_municipio:bigint; id_estado:bigint; codigo:character varying; descuento:numeric! D; limite_credito:numeric! D; id_cliente_clasifica:bigint!; id_inv_producto_incidencia:bigint; fecha_ingreso:date; num_empleados:integer D; id_cliente_tamano:bigint; registro_patronal:character varying; rama_empresarial:character varying; giro:character varying; actividad:character varying; id_cc_lista:bigint; id_cliente_origen:bigint; convenio:character varying; exclusivo:boolean D; imagen:bytea; twitter:character varying; whatsapp:character varying; id_rh_empleado:bigint; referencia_bancaria:character varying D; id_cliente_potencial:bigint; dias:integer D; hora_limite:time without time zone D; id_cliente:bigint; id_con_catalogo_anticipo:bigint D; id_cliente_agrupacion:bigint; con_saldo:numeric D; cuenta_destino:character varying; id_fin_banco_catalogo:bigint; id_doc_cobro:bigint; id_fiscal:character varying D; coaseguro:numeric D; deducible:numeric D; id_doc_impuesto_aseguradora:bigint; id_doc_impuesto_descuento:bigint; id_doc_impuesto_adicional:bigint; id_sat_metodopago:bigint; id_sat_formapago:bigint; id_sat_usocfdi:bigint; id_facebook:character varying; password:text; id_doc_estatus:bigint D; token:character varying; observaciones:text; id_sat_regimenfiscal:bigint; logo:bytea; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint; motivo_registro:character varying; url:character varying D.
- FOREIGN KEY `cliente_id_doc_estatus_fkey` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_id_sat_formapago_fkey` (id_sat_formapago) → public.doc_cobro (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_id_sat_metodopago_fkey` (id_sat_metodopago) → public.doc_venta_metodopago (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_id_sat_regimenfiscal_fkey` (id_sat_regimenfiscal) → public.sat_regimenfiscal (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_id_sat_usocfdi_fkey` (id_sat_usocfdi) → public.sat_usocfdi (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_estatus` (estatus) → public.cliente_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cc_lista` (id_cc_lista) → public.cc_lista (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_agrupacion` (id_cliente_agrupacion) → public.cliente_agrupacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_clasifica` (id_cliente_clasifica) → public.cliente_clasifica (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_origen` (id_cliente_origen) → public.cliente_origen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_potencial` (id_cliente_potencial) → public.cliente_potencial (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_tamano` (id_cliente_tamano) → public.cliente_tamano (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo` (id_con_catalogo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_anticipo` (id_con_catalogo_anticipo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_cobro` (id_doc_cobro) → public.doc_cobro (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_impuesto_adicional` (id_doc_impuesto_adicional) → public.doc_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_impuesto_aseguradora` (id_doc_impuesto_aseguradora) → public.doc_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_impuesto_descuento` (id_doc_impuesto_descuento) → public.doc_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_estado` (id_estado) → public.estado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_banco_catalogo` (id_fin_banco_catalogo) → public.fin_banco_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto_incidencia` (id_inv_producto_incidencia) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_municipio` (id_municipio) → public.municipio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_cliente` (id)
Índices: pk_id_cliente (id) UNIQUE.

#### public.cliente_addenda (S1 fila 230)
Columnas: id:bigint! D; descripcion:character varying; id_cliente:bigint; valor:character varying; addenda:boolean D; complemento:boolean D.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_addenda_pkey` (id)
Índices: cliente_addenda_pkey (id) UNIQUE.

#### public.cliente_addenda_atributo (S1 fila 231)
Columnas: id:bigint! D; descripcion:character varying; contenido:character varying; id_cliente_addenda_elemento:bigint; orden:character varying D.
- FOREIGN KEY `fk_id_cliente_addenda_elemento` (id_cliente_addenda_elemento) → public.cliente_addenda_elemento (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_addenda_atributo_pkey` (id)
Índices: cliente_addenda_atributo_pkey (id) UNIQUE.

#### public.cliente_addenda_elemento (S1 fila 233)
Columnas: id:bigint! D; id_padre:bigint; descripcion:character varying; id_cliente_addenda:bigint; recursivo:boolean D; identificador:character varying D; namespace:character varying D; namespace2:character varying D; schemalocation:character varying D; contenido:character varying D; obligatorio:boolean D; orden:integer D.
- FOREIGN KEY `fk_id_cliente_addenda` (id_cliente_addenda) → public.cliente_addenda (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_addenda_elemento_pkey` (id)
Índices: cliente_addenda_elemento_pkey (id) UNIQUE.

#### public.cliente_agrupacion (S1 fila 236)
Columnas: id:bigint!; descripcion:character varying.
- PRIMARY KEY `cliente_agrupacion_pkey` (id)
Índices: cliente_agrupacion_pkey (id) UNIQUE.

#### public.cliente_banco (S1 fila 237)
Columnas: id:bigint! D; id_cliente:bigint!; id_fin_banco_catalogo:bigint; sucursal:character varying; cuenta:character varying.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_banco_catalogo` (id_fin_banco_catalogo) → public.fin_banco_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_cliente_banco` (id)
Índices: pk_id_cliente_banco (id) UNIQUE.

#### public.cliente_checklist (S1 fila 239)
Columnas: id:bigint! D; id_cliente:bigint!; id_cliente_checklist_componente:bigint!; fecha:timestamp without time zone D; cantidad:numeric; completo:boolean D; observaciones:character varying; imagen:bytea; nombre_archivo:character varying.
- FOREIGN KEY `cliente_checklist_id_cliente_checklist_componente_fkey` (id_cliente_checklist_componente) → public.cliente_checklist_componente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_checklist_id_cliente_fkey` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_checklist_pkey` (id)
Índices: cliente_checklist_pkey (id) UNIQUE.

#### public.cliente_checklist_componente (S1 fila 240)
Columnas: id:bigint! D; descripcion:character varying; cantidad:numeric; obligatorio:boolean D.
- PRIMARY KEY `cliente_checklist_componente_pkey` (id)
Índices: cliente_checklist_componente_pkey (id) UNIQUE.

#### public.cliente_clasifica (S1 fila 243)
Columnas: id:bigint! D; descripcion:character varying; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint.
- FOREIGN KEY `cliente_clasifica_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_cliente_clasifica` (id)
Índices: pk_id_cliente_clasifica (id) UNIQUE.

#### public.cliente_clasifica_precio (S1 fila 245)
Columnas: id:bigint! D; id_cliente_clasifica:bigint!; id_inv_precio:bigint!; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint.
- FOREIGN KEY `cliente_clasifica_precio_id_cliente_clasifica_fkey` (id_cliente_clasifica) → public.cliente_clasifica (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_clasifica_precio_id_inv_precio_fkey` (id_inv_precio) → public.inv_precio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_clasifica_precio_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_clasifica_precio_pkey` (id)
Índices: cliente_clasifica_precio_pkey (id) UNIQUE.

#### public.cliente_concepto (S1 fila 247)
Columnas: id:bigint! D; id_cliente:bigint!; id_inv_producto:bigint!; funcion:text; descuento:boolean.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_concepto_pkey` (id)
Índices: cliente_concepto_pkey (id) UNIQUE.

#### public.cliente_consignacion (S1 fila 249)
Columnas: id:bigint! D; id_cliente:bigint; id_rh_empleado:bigint; id_con_activo:bigint; cantidad:numeric; comentarios:character varying; fecha:timestamp without time zone D; id_doc_tipo:bigint! D; folio:bigint; id_doc_estatus:bigint! D.
- FOREIGN KEY `cliente_consignacion_id_doc_estatus_fkey` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_consignacion_id_doc_tipo_fkey` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_activo` (id_con_activo) → public.con_activo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_consignacion_pkey` (id)
Índices: cliente_consignacion_pkey (id) UNIQUE.

#### public.cliente_consignacion_devolucion (S1 fila 250)
Columnas: id:bigint! D; id_cliente_consignacion:bigint; id_rh_empleado:bigint; cantidad:numeric; comentarios:character varying; fecha:timestamp without time zone D; id_doc_estatus:bigint! D.
- FOREIGN KEY `cliente_consignacion_devolucion_id_doc_estatus_fkey` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_consignacion` (id_cliente_consignacion) → public.cliente_consignacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_consignacion_devolucion_pkey` (id)
Índices: cliente_consignacion_devolucion_pkey (id) UNIQUE.

#### public.cliente_consignacion_estatus (S1 fila 252)
Columnas: id:bigint! D; id_cliente_consignacion:bigint!; id_doc_estatus:bigint! D; id_rh_empleado:bigint!; fecha:timestamp without time zone! D; descripcion:character varying; referencia:character varying; id_doc_estatus_causa:bigint; id_con_poliza_encabezado:bigint.
- FOREIGN KEY `fk_id_cliente_consignacion` (id_cliente_consignacion) → public.cliente_consignacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_poliza_encabezado` (id_con_poliza_encabezado) → public.con_poliza_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus_causa` (id_doc_estatus_causa) → public.doc_estatus_causa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_consignacion_estatus_pkey` (id)
Índices: cliente_consignacion_estatus_pkey (id) UNIQUE.

#### public.cliente_contacto (S1 fila 255)
Columnas: id:bigint! D; nombre:character varying; id_cliente:bigint; cargo:character varying D; departamento:character varying D; cumple:date; tel_movil:character varying D; tel_oficina:character varying D; tel_fax:character varying D; tel_casa:character varying D; tel_radio:character varying D; correo:character varying D; correo_alterno:character varying D; calle:character varying D; num_ext:character varying D; num_int:character varying D; colonia:character varying D; codigo:character varying; id_municipio:bigint; observaciones:text; clave:character varying D; id_estado:bigint; id_pais:bigint; empresa:character varying D; id_crm_contacto_tipo:bigint; id_rh_empleado:bigint; twitter:character varying; whatsapp:character varying; id_crm_relacion:bigint D; fecha:timestamp without time zone D; id_crm_contacto_clasificacion:bigint; id_cliente_origen:bigint; id_cliente_potencial:bigint; id_crm_contacto_nivel:bigint; usuario:character varying; password:character varying; id_crm_fase:bigint; id_rh_estado_civil:bigint; imagen:bytea; id_sys_idioma:bigint! D; id_crm_campana:bigint; sitioweb:character varying D; credencial:character varying; id_rh_empleado_registro:bigint! D; id_crm_etiqueta:bigint; id_crm_actividad_grupo:bigint; activo_wa:boolean D; id_crm_mensaje_canal:bigint.
- FOREIGN KEY `cliente_contacto_id_crm_actividad_grupo_fkey` (id_crm_actividad_grupo) → public.crm_actividad_grupo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_contacto_id_crm_campana_fkey` (id_crm_campana) → public.crm_campana (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_contacto_id_crm_etiqueta_fkey` (id_crm_etiqueta) → public.crm_etiqueta (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_contacto_id_crm_mensaje_canal_fkey` (id_crm_mensaje_canal) → public.crm_mensaje_canal (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_contacto_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_contacto_id_sys_idioma_fkey` (id_sys_idioma) → public.sys_idioma (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_origen` (id_cliente_origen) → public.cliente_origen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_potencial` (id_cliente_potencial) → public.cliente_potencial (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_contacto_clasificacion` (id_crm_contacto_clasificacion) → public.crm_contacto_clasificacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_contacto_nivel` (id_crm_contacto_nivel) → public.crm_contacto_nivel (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_contacto_tipo` (id_crm_contacto_tipo) → public.crm_contacto_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_fase` (id_crm_fase) → public.crm_fase (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_relacion` (id_crm_relacion) → public.crm_relacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_estado` (id_estado) → public.estado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_municipio` (id_municipio) → public.municipio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_pais` (id_pais) → public.pais (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_estado_civil` (id_rh_estado_civil) → public.rh_estado_civil (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_cliente_contacto` (id)
- UNIQUE `uq_credencial` (credencial)
Índices: pk_id_cliente_contacto (id) UNIQUE; uq_credencial (credencial) UNIQUE.

#### public.cliente_contacto_comentario (S1 fila 256)
Columnas: id:bigint! D; id_rh_empleado:bigint!; id_cliente_contacto:bigint; fecha:timestamp without time zone D; comentario:text; leido:boolean D.
- FOREIGN KEY `fk_id_cliente_contacto` (id_cliente_contacto) → public.cliente_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_contacto_comentario_pkey` (id)
Índices: cliente_contacto_comentario_pkey (id) UNIQUE.

#### public.cliente_contacto_cotiza (S1 fila 258)
Columnas: id:bigint! D; id_cliente_contacto:bigint!; id_inv_producto:bigint!.
- FOREIGN KEY `fk_id_cliente_contacto` (id_cliente_contacto) → public.cliente_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_contacto_cotiza_pkey` (id)
Índices: cliente_contacto_cotiza_pkey (id) UNIQUE.

#### public.cliente_contacto_empleado (S1 fila 260)
Columnas: id:bigint! D; id_rh_empleado:bigint; id_cliente_contacto:bigint.
- FOREIGN KEY `fk_id_cliente_contacto` (id_cliente_contacto) → public.cliente_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_cliente_contacto_empleado` (id)
Índices: pk_id_cliente_contacto_empleado (id) UNIQUE.

#### public.cliente_contacto_extra (S1 fila 262)
Columnas: id:bigint! D; descripcion:character varying.
- PRIMARY KEY `cliente_contacto_extra_pkey` (id)
Índices: cliente_contacto_extra_pkey (id) UNIQUE.

#### public.cliente_contacto_extra_info (S1 fila 264)
Columnas: id:bigint! D; id_cliente_contacto:bigint!; id_cliente_contacto_extra:bigint!; descripcion:character varying.
- FOREIGN KEY `fk_id_cliente_contacto` (id_cliente_contacto) → public.cliente_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_contacto_extra_info_pkey` (id)
Índices: cliente_contacto_extra_info_pkey (id) UNIQUE.

#### public.cliente_contacto_gustos (S1 fila 266)
Columnas: id:bigint! D; id_cliente_contacto:bigint!; id_inv_producto:bigint; fecha:timestamp without time zone D; gusto:boolean D; vista:boolean D; interesa:boolean D.
- FOREIGN KEY `fk_id_cliente_contacto` (id_cliente_contacto) → public.cliente_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_contacto_gustos_pkey` (id)
Índices: cliente_contacto_gustos_pkey (id) UNIQUE.

#### public.cliente_contacto_imagen (S1 fila 269)
Columnas: id:bigint! D; id_cliente_contacto:bigint; nombre:character varying; archivo:bytea; descripcion:character varying.
- FOREIGN KEY `fk_id_cliente_contacto` (id_cliente_contacto) → public.cliente_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_contacto_imagen_pkey` (id)
Índices: cliente_contacto_imagen_pkey (id) UNIQUE.

#### public.cliente_contacto_interes (S1 fila 271)
Columnas: id:bigint! D; id_cliente_contacto:bigint!; id_inv_catalogo:bigint!.
- FOREIGN KEY `fk_id_cliente_contacto` (id_cliente_contacto) → public.cliente_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_catalogo` (id_inv_catalogo) → public.inv_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_contacto_interes_pkey` (id)
Índices: cliente_contacto_interes_pkey (id) UNIQUE.

#### public.cliente_contacto_log (S1 fila 273)
Columnas: id:bigint! D; id_cliente_contacto:bigint!; id_rh_empleado_registro:bigint!; fecha_registro:timestamp without time zone D; observaciones:character varying.
- FOREIGN KEY `cliente_contacto_log_id_cliente_contacto_fkey` (id_cliente_contacto) → public.cliente_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_contacto_log_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_contacto_log_pkey` (id)
Índices: cliente_contacto_log_pkey (id) UNIQUE.

#### public.cliente_contrato (S1 fila 275)
Columnas: id:bigint! D; descripcion:character varying; contrato:text; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint; archivo:bytea.
- FOREIGN KEY `cliente_contrato_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_contrato_pkey` (id)
Índices: cliente_contrato_pkey (id) UNIQUE.

#### public.cliente_contrato_cliente (S1 fila 276)
Columnas: id:bigint! D; id_cliente_contrato:bigint!; id_cliente:bigint!; fecha:date!; fecha_inicia:date!; fecha_termina:date; contrato:text; archivo:bytea.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_contrato` (id_cliente_contrato) → public.cliente_contrato (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_contrato_cliente_pkey` (id)
Índices: cliente_contrato_cliente_pkey (id) UNIQUE.

#### public.cliente_contrato_estatus (S1 fila 278)
Columnas: id:bigint! D; descripcion:character varying.
- PRIMARY KEY `pk_id_cliente_contrato_estatus` (id)
Índices: pk_id_cliente_contrato_estatus (id) UNIQUE.

#### public.cliente_contrato_variable (S1 fila 281)
Columnas: id:bigint! D; descripcion:character varying; dato:text.
- PRIMARY KEY `cliente_contrato_variable_pkey` (id)
Índices: cliente_contrato_variable_pkey (id) UNIQUE.

#### public.cliente_convenio (S1 fila 283)
Columnas: id:bigint! D; descripcion:character varying; id_cliente:bigint; id_cliente_domicilio:bigint.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_domicilio` (id_cliente_domicilio) → public.cliente_domicilio (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_convenio_pkey` (id)
Índices: cliente_convenio_pkey (id) UNIQUE.

#### public.cliente_distribucion (S1 fila 285)
Columnas: id:bigint! D; descripcion:character varying.
- PRIMARY KEY `pk_id_cliente_distribucion` (id)
Índices: pk_id_cliente_distribucion (id) UNIQUE.

#### public.cliente_distribucion_lista (S1 fila 287)
Columnas: id_cliente:bigint; id_cliente_distribucion:bigint.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_distribucion` (id_cliente_distribucion) → public.cliente_distribucion (id); DELETE NO ACTION, UPDATE NO ACTION

#### public.cliente_domicilio (S1 fila 288)
Columnas: id:bigint! D; id_cliente:bigint!; calle:character varying!; colonia:character varying; num_ext:character varying; num_int:character varying; id_municipio:bigint; cp:character varying!; nombre:character varying!; id_rh_empleado:bigint; localidad:character varying; id_localidad:bigint; id_colonia:bigint; id_estado:bigint; pais:character varying; correo:character varying; fiscal:boolean D; centrotrabajo:boolean D.
- FOREIGN KEY `cliente_domicilio_id_colonia_fkey` (id_colonia) → public.colonia (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_domicilio_id_estado_fkey` (id_estado) → public.estado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `cliente_domicilio_id_localidad_fkey` (id_localidad) → public.localidad (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_municipio` (id_municipio) → public.municipio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_cliente_domicilio` (id)
Índices: pk_id_cliente_domicilio (id) UNIQUE.

#### public.cliente_domicilio_correo (S1 fila 289)
Columnas: id:bigint! D; id_cliente_domicilio:bigint; correo:character varying; correo_copia:character varying; correo_oculta:character varying.
- FOREIGN KEY `fk_id_cliente_domicilio` (id_cliente_domicilio) → public.cliente_domicilio (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_domicilio_correo_pkey` (id)
Índices: cliente_domicilio_correo_pkey (id) UNIQUE.

#### public.cliente_domicilio_parametro (S1 fila 292)
Columnas: id:bigint! D; id_cliente_domicilio:bigint!; id_cliente_parametro:bigint!; numerico:numeric; texto:character varying; fecha:date; id_cliente_parametro_opciones:bigint; observaciones:character varying.
- FOREIGN KEY `fk_id_cliente_domicilio` (id_cliente_domicilio) → public.cliente_domicilio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_parametro` (id_cliente_parametro) → public.cliente_parametro (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_parametro_opciones` (id_cliente_parametro_opciones) → public.cliente_parametro_opciones (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_domicilio_parametro_pkey` (id)
Índices: cliente_domicilio_parametro_pkey (id) UNIQUE.

#### public.cliente_empleado (S1 fila 294)
Columnas: id:bigint! D; id_rh_empleado:bigint; id_cliente:bigint; id_cliente_contacto:bigint.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_contacto` (id_cliente_contacto) → public.cliente_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_empleado_pkey` (id)
Índices: cliente_empleado_pkey (id) UNIQUE.

#### public.cliente_estatus (S1 fila 296)
Columnas: id:bigint! D; descripcion:character varying; color:character varying(7) D.
- PRIMARY KEY `pk_id_cliente_estatus` (id)
Índices: pk_id_cliente_estatus (id) UNIQUE.

#### public.cliente_extra (S1 fila 298)
Columnas: id:bigint! D; descripcion:character varying; observaciones:text.
- PRIMARY KEY `pk_id_cliente_extra` (id)
Índices: pk_id_cliente_extra (id) UNIQUE.

#### public.cliente_extra_info (S1 fila 300)
Columnas: id:bigint! D; descripcion:text; id_cliente_extra:bigint!; id_cliente:bigint!.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_extra` (id_cliente_extra) → public.cliente_extra (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_extra_info_pkey` (id)
Índices: cliente_extra_info_pkey (id) UNIQUE.

#### public.cliente_imagen (S1 fila 302)
Columnas: id:bigint! D; id_cliente:bigint!; descripcion:character varying; imagen:bytea; nombre_archivo:character varying; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint; tumbnail:bytea.
- FOREIGN KEY `cliente_imagen_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_cliente_imagen` (id)
Índices: pk_id_cliente_imagen (id) UNIQUE.

#### public.cliente_inv_producto (S1 fila 304)
Columnas: id:bigint! D; id_cliente:bigint!; id_inv_producto:bigint!.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_inv_producto_pkey` (id)
Índices: cliente_inv_producto_pkey (id) UNIQUE.

#### public.cliente_inv_producto_impuesto (S1 fila 306)
Columnas: id:bigint! D; id_cliente_inv_producto:bigint!; id_doc_impuesto:bigint!.
- FOREIGN KEY `fk_id_cliente_inv_producto` (id_cliente_inv_producto) → public.cliente_inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_impuesto` (id_doc_impuesto) → public.doc_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_inv_producto_impuesto_pkey` (id)
Índices: cliente_inv_producto_impuesto_pkey (id) UNIQUE.

#### public.cliente_moneda (S1 fila 308)
Columnas: id:bigint! D; id_cliente:bigint!; id_fin_moneda:bigint!.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_moneda` (id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_moneda_pkey` (id)
Índices: cliente_moneda_pkey (id) UNIQUE.

#### public.cliente_origen (S1 fila 310)
Columnas: id:bigint!; descripcion:character varying.
- PRIMARY KEY `id_cliente_origen` (id)
Índices: id_cliente_origen (id) UNIQUE.

#### public.cliente_parametro (S1 fila 311)
Columnas: id:bigint! D; id_frm_campo_tipo:bigint!; descripcion:character varying; orden:numeric; tabla:character varying; columna:character varying; condicion:character varying; obligatorio:boolean D; observaciones:text.
- FOREIGN KEY `fk_id_frm_campo_tipo` (id_frm_campo_tipo) → public.frm_campo_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_parametro_pkey` (id)
Índices: cliente_parametro_pkey (id) UNIQUE.

#### public.cliente_parametro_opcion (S1 fila 313)
Columnas: id:bigint! D; descripcion:character varying; valor:numeric; fecha:date; orden:numeric.
- PRIMARY KEY `cliente_parametro_opcion_pkey` (id)
Índices: cliente_parametro_opcion_pkey (id) UNIQUE.

#### public.cliente_parametro_opciones (S1 fila 315)
Columnas: id:bigint! D; id_cliente_parametro:bigint!; id_cliente_parametro_opcion:bigint!.
- FOREIGN KEY `fk_id_cliente_parametro` (id_cliente_parametro) → public.cliente_parametro (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_parametro_opcion` (id_cliente_parametro_opcion) → public.cliente_parametro_opcion (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_parametro_opciones_pkey` (id)
Índices: cliente_parametro_opciones_pkey (id) UNIQUE.

#### public.cliente_periodicidad (S1 fila 317)
Columnas: id:bigint! D; id_cliente:bigint!; id_periodicidad:bigint!; porcentaje:numeric D; formula:text.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_periodicidad` (id_periodicidad) → public.periodicidad (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_periodicidad_pkey` (id)
Índices: cliente_periodicidad_pkey (id) UNIQUE.

#### public.cliente_potencial (S1 fila 319)
Columnas: id:bigint! D; codigo:character varying; nombre:character varying; id_cliente_potencial_clasifica:bigint!; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint.
- FOREIGN KEY `cliente_potencial_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_potencial_clasifica` (id_cliente_potencial_clasifica) → public.cliente_potencial_clasifica (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_potencial_pkey` (id)
Índices: cliente_potencial_pkey (id) UNIQUE.

#### public.cliente_potencial_clasifica (S1 fila 320)
Columnas: id:bigint!; descripcion:character varying.
- PRIMARY KEY `cliente_potencial_clasifica_pkey` (id)
Índices: cliente_potencial_clasifica_pkey (id) UNIQUE.

#### public.cliente_potencial_contacto (S1 fila 321)
Columnas: id:bigint! D; nombre:character varying; id_cliente_potencial:bigint; cargo:character varying; departamento:character varying; cumple:date; tel_movil:character varying; tel_oficina:character varying; tel_fax:character varying; tel_casa:character varying; tel_radio:character varying; correo:character varying; correo_alterno:character varying; calle:character varying; num_ext:character varying; num_int:character varying; colonia:character varying; codigo:character varying; id_municipio:bigint; observaciones:text; clave:character varying; empresa:character varying; id_crm_contacto_tipo:bigint; id_rh_empleado:bigint.
- FOREIGN KEY `fk_id_cliente_potencial` (id_cliente_potencial) → public.cliente_potencial (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_contacto_tipo` (id_crm_contacto_tipo) → public.crm_contacto_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_municipio` (id_municipio) → public.municipio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_potencial_contacto_pkey` (id)
Índices: cliente_potencial_contacto_pkey (id) UNIQUE.

#### public.cliente_potencial_domicilio (S1 fila 323)
Columnas: id:bigint! D; id_cliente_potencial:bigint!; calle:character varying!; colonia:character varying!; num_ext:character varying; num_int:character varying; id_municipio:bigint; cp:character varying!; nombre:character varying!; id_rh_empleado:bigint; correo:character varying; localidad:character varying.
- FOREIGN KEY `fk_id_cliente_potencial` (id_cliente_potencial) → public.cliente_potencial (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_municipio` (id_municipio) → public.municipio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_potencial_domicilio_pkey` (id)
Índices: cliente_potencial_domicilio_pkey (id) UNIQUE.

#### public.cliente_potencial_imagen (S1 fila 326)
Columnas: id:bigint! D; id_cliente_potencial:bigint!; descripcion:character varying; imagen:bytea; nombre_archivo:character varying; tumbnail:bytea.
- FOREIGN KEY `fk_id_cliente_potencial` (id_cliente_potencial) → public.cliente_potencial (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_potencial_imagen_pkey` (id)
Índices: cliente_potencial_imagen_pkey (id) UNIQUE.

#### public.cliente_producto_unidad (S1 fila 328)
Columnas: id:bigint! D; id_cliente:bigint!; id_producto_unidad:bigint!; equivalencia:character varying.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_producto_unidad` (id_producto_unidad) → public.producto_unidad (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_producto_unidad_pkey` (id)
Índices: cliente_producto_unidad_pkey (id) UNIQUE.

#### public.cliente_rh_empleado (S1 fila 330)
Columnas: id:bigint! D; id_rh_empleado:bigint; id_cliente_domicilio:bigint; id_clb_membresia:bigint; id_cliente_contacto:bigint; id_proveedor:bigint; id_pe_alumno:bigint; id_empleado:bigint; id_hos_paciente:bigint.
- FOREIGN KEY `cliente_rh_empleado_id_hos_paciente_fkey` (id_hos_paciente) → public.hos_paciente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_clb_membresia` (id_clb_membresia) → public.clb_membresia (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_contacto` (id_cliente_contacto) → public.cliente_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_domicilio` (id_cliente_domicilio) → public.cliente_domicilio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_empleado` (id_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_pe_alumno` (id_pe_alumno) → public.pe_alumno (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_proveedor` (id_proveedor) → public.proveedor (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_cliente_rh_empleado` (id)
Índices: pk_id_cliente_rh_empleado (id) UNIQUE.

#### public.cliente_solicitud (S1 fila 332)
Columnas: id:bigint! D; id_cliente:bigint; descripcion:character varying; obligatorio:boolean D.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_solicitud_pkey` (id)
Índices: cliente_solicitud_pkey (id) UNIQUE.

#### public.cliente_solicitud_valor (S1 fila 334)
Columnas: id:bigint! D; id_cliente_solicitud:bigint; valor:text; referencia:character varying; id_hos_admision:bigint.
- FOREIGN KEY `fk_id_cliente_solicitud` (id_cliente_solicitud) → public.cliente_solicitud (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_admision` (id_hos_admision) → public.hos_admision (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_solicitud_valor_pkey` (id)
Índices: cliente_solicitud_valor_pkey (id) UNIQUE.

#### public.cliente_sucursal (S1 fila 336)
Columnas: id:bigint!; nombre:character varying(255)!; paterno:character varying(50); materno:character varying(50); calle:character varying(100); colonia:character varying(100); num_ext:character varying(32); num_int:character varying(32); tipo:integer; correo:character varying(100); tel_fax:character varying(15); tel_oficina:character varying(15); tel_movil:character varying(15); contacto1:character varying(100); contacto2:character varying(100); cp:bigint; estatus:bigint!; id_municipio:bigint; id_cliente:bigint!; id_rh_empleado:bigint!; id_estado:bigint.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_sucursal_tipo` (tipo) → public.cliente_sucursal_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_estado` (id_estado) → public.estado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_estatus` (estatus) → public.estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_municipio` (id_municipio) → public.municipio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_cliente_sucursal` (id)
Índices: pk_id_cliente_sucursal (id) UNIQUE.

#### public.cliente_sucursal_tipo (S1 fila 337)
Columnas: id:bigint!; descripcion:character varying(100).
- PRIMARY KEY `pk_id_cliente_sucursal_tipo` (id)
Índices: pk_id_cliente_sucursal_tipo (id) UNIQUE.

#### public.cliente_sunat (S1 fila 338)
Columnas: ruc:character varying!; nombre:character varying; estatus:character varying; condicion:character varying; ubigeo:character varying; tipo_via:character varying; nombre_via:character varying; codigo_zona:character varying; tipo_zona:character varying; numero:character varying; interior:character varying; lote:character varying; departamento:character varying; manzana:character varying; kilometro:character varying; id:bigint! D; correo:character varying D.
- PRIMARY KEY `cliente_sunat_pkey` (id)
Índices: cliente_sunat_pkey (id) UNIQUE.

#### public.cliente_tamano (S1 fila 340)
Columnas: id:bigint!; descripcion:character varying.
- PRIMARY KEY `id_cliente_tamano` (id)
Índices: id_cliente_tamano (id) UNIQUE.

#### public.doc_venta_adeudos (S1 fila 1039)
Columnas: id_clb_membresia_adeudo:bigint.

#### public.doc_venta_agrupar (S1 fila 1040)
Columnas: id_doc_venta_encabezado:bigint!; id_rh_empleado:bigint!; importe:numeric(18,2)!.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION

#### public.doc_venta_anticipo (S1 fila 1041)
Columnas: id:bigint! D; cantidad:numeric! D; observaciones:text; id_doc_venta_encabezado:bigint!; id_fin_movimiento_encabezado:bigint!; fecha:date! D; id_con_poliza_encabezado:bigint; referencia:character varying.
- FOREIGN KEY `fk_id_con_poliza_encabezado` (id_con_poliza_encabezado) → public.con_poliza_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_movimiento_encabezado` (id_fin_movimiento_encabezado) → public.fin_movimiento_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_doc_venta_anticipo` (id)
Índices: pk_id_doc_venta_anticipo (id) UNIQUE.

#### public.doc_venta_archivo (S1 fila 1043)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint; nombre:character varying; archivo:bytea; fecha:timestamp without time zone D; observaciones:character varying; id_rh_empleado:bigint; tumbnail:bytea; id_doc_venta_archivo_clasificacion:bigint! D.
- FOREIGN KEY `doc_venta_archivo_id_doc_venta_archivo_clasificacion_fkey` (id_doc_venta_archivo_clasificacion) → public.doc_venta_archivo_clasificacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_archivo_pkey` (id)
Índices: doc_venta_archivo_pkey (id) UNIQUE.

#### public.doc_venta_archivo_clasificacion (S1 fila 1044)
Columnas: id:bigint! D; descripcion:character varying!.
- CHECK `doc_venta_archivo_clasificacion_descripcion_check` (descripcion); expresión no reproducida
- PRIMARY KEY `doc_venta_archivo_clasificacion_pkey` (id)
- UNIQUE `doc_venta_archivo_clasificacion_descripcion_key` (descripcion)
Índices: doc_venta_archivo_clasificacion_descripcion_key (descripcion) UNIQUE; doc_venta_archivo_clasificacion_pkey (id) UNIQUE.

#### public.doc_venta_auxiliar (S1 fila 1047)
Columnas: id:bigint! D; id_doc_venta_detalle:bigint!; id_inv_stock_auxiliar:bigint!; cantidad:numeric!.
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_stock_auxiliar` (id_inv_stock_auxiliar) → public.inv_stock_auxiliar (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_auxiliar_pkey` (id)
Índices: doc_venta_auxiliar_pkey (id) UNIQUE.

#### public.doc_venta_clasificador (S1 fila 1049)
Columnas: id:bigint!; descripcion:character varying.
- PRIMARY KEY `doc_venta_clasificador_pkey` (id)
Índices: doc_venta_clasificador_pkey (id) UNIQUE.

#### public.doc_venta_comentario (S1 fila 1050)
Columnas: id:bigint! D; id_rh_empleado:bigint; id_doc_venta_encabezado:bigint!; fecha:timestamp without time zone D; comentario:text; leido:boolean D.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_comentario_pkey` (id)
Índices: doc_venta_comentario_pkey (id) UNIQUE.

#### public.doc_venta_comentario_notificado (S1 fila 1052)
Columnas: id:bigint! D; id_doc_venta_comentario:bigint; id_rh_empleado:bigint; entregado:timestamp without time zone; leido:timestamp without time zone.
- FOREIGN KEY `doc_venta_comentario_notificado_id_doc_venta_comentario_fkey` (id_doc_venta_comentario) → public.doc_venta_comentario (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_comentario_notificado_id_rh_empleado_fkey` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_comentario_notificado_pkey` (id)
Índices: doc_venta_comentario_notificado_pkey (id) UNIQUE.

#### public.doc_venta_comision (S1 fila 1054)
Columnas: id:bigint! D; id_rh_empleado:bigint!; id_doc_venta_detalle:bigint!; id_nom_prenomina_percepcion:bigint; porcentaje:numeric D; comision:numeric D; id_doc_estatus:bigint; observaciones:character varying; id_inv_producto:character varying.
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_nom_prenomina_percepcion` (id_nom_prenomina_percepcion) → public.nom_prenomina_percepcion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_comision_pkey` (id)
Índices: doc_venta_comision_pkey (id) UNIQUE.

#### public.doc_venta_conceptos (S1 fila 1056)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint; descripcion:text; importe:numeric D.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_conceptos_pkey` (id)
Índices: doc_venta_conceptos_pkey (id) UNIQUE.

#### public.doc_venta_conceptos_archivo (S1 fila 1057)
Columnas: id:bigint! D; id_doc_venta_conceptos:bigint; archivo:bytea; nombre:character varying.
- FOREIGN KEY `fk_id_doc_venta_conceptos` (id_doc_venta_conceptos) → public.doc_venta_conceptos (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_conceptos_archivo_pkey` (id)
Índices: doc_venta_conceptos_archivo_pkey (id) UNIQUE.

#### public.doc_venta_convertido (S1 fila 1060)
Columnas: id_doc_venta_encabezado_origen:bigint!; id_doc_venta_encabezado_destino:bigint!.
- FOREIGN KEY `fk_id_doc_venta_encabezado_destino` (id_doc_venta_encabezado_destino) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado_origen` (id_doc_venta_encabezado_origen) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION

#### public.doc_venta_costo (S1 fila 1061)
Columnas: id:bigint! D; id_doc_venta_detalle:bigint!; id_doc_compra_detalle:bigint!; id_inv_producto:bigint!; id_fin_moneda:bigint!; cantidad:numeric; costo_ml:numeric; costo_me:numeric; tc:numeric.
- FOREIGN KEY `fk_id_doc_compra_detalle` (id_doc_compra_detalle) → public.doc_compra_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_moneda` (id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_costo_pkey` (id)
Índices: doc_venta_costo_pkey (id) UNIQUE.

#### public.doc_venta_descuento (S1 fila 1063)
Columnas: id:bigint! D; activo:boolean D; descripcion:character varying; descuento:numeric.
- CHECK `doc_venta_descuento_descuento_check` (descuento); expresión no reproducida
- PRIMARY KEY `doc_venta_descuento_pkey` (id)
Índices: doc_venta_descuento_pkey (id) UNIQUE.

#### public.doc_venta_detalle (S1 fila 1065)
Columnas: id_doc_venta_encabezado:bigint!; id_inv_producto:bigint!; cantidad:numeric(15,6)!; descuento:numeric! D; precio:numeric(17,6)!; id:bigint!; importe:numeric(17,6); codigo:character varying; observaciones:character varying; descripcion:character varying; id_inv_producto_extra:bigint; despachado:boolean D; liberado:boolean D; conteo:integer! D; cuenta:character varying; descuento_general:numeric D; comanda:character varying; hora:timestamp without time zone D; tc:numeric D; ped_numero:character varying; ped_fecha:date; ped_aduana:character varying; id_rh_empleado:bigint; id_doc_venta_detalle_agrupa:bigint; id_doc_tipo_conversion:bigint; eliminar:boolean D; id_doc_venta_detalle:bigint; agrupadora:boolean D; id_clb_membresia_adeudo:bigint; fecha_vencimiento:date; id_rh_empleado_anticipo:bigint; id_clb_membresia_contacto_anticipo:bigint; id_doc_tiempo:bigint; id_inv_ubicacion:bigint D; aceptado:boolean D; id_tal_equipo:bigint; id_ren_equipo:bigint; precio_original:numeric; id_fin_moneda:bigint; id_inv_propiedad:bigint; prop_valor:character varying; prop_serie:character varying; prop_texto:character varying; prop_fecha:date; id_doc_venta_detalle_origen:bigint; archivo:bytea; id_rh_empleado_entrega:bigint; fecha_entrega:timestamp without time zone D; id_inv_almacen:bigint; afecta_inventario:boolean D; hospitalizado:boolean D; utilidad:numeric D; id_doc_estatus:bigint; bloqueado:boolean! D; costo:numeric D; id_doc_venta_descuento:bigint; id_inv_producto_origen:bigint; id_producto_unidad_equivale_detalle:bigint; alterno:character varying; partida:integer; cuentapredial:character varying D; taller:boolean D; aduana_peso:numeric; aduana_fraccion_arancelaria:character varying; aduana_fraccion_descripcion:character varying; aduana_unidad:character varying; aduana_unidad_descripcion:character varying.
- FOREIGN KEY `doc_venta_detalle_id_doc_venta_descuento_fkey` (id_doc_venta_descuento) → public.doc_venta_descuento (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_detalle_id_inv_producto_origen_fkey` (id_inv_producto_origen) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_detalle_id_producto_unidad_equivale_detalle_fkey` (id_producto_unidad_equivale_detalle) → public.producto_unidad_equivale_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_detalle_id_producto_unidad_equivale_detalle_fkey1` (id_producto_unidad_equivale_detalle) → public.producto_unidad_equivale_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_clb_membresia_adeudo` (id_clb_membresia_adeudo) → public.clb_membresia_adeudo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_clb_membresia_contacto_anticipo` (id_clb_membresia_contacto_anticipo) → public.clb_membresia_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tiempo` (id_doc_tiempo) → public.doc_tiempo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo_conversion` (id_doc_tipo_conversion) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle_agrupa` (id_doc_venta_detalle_agrupa) → public.doc_venta_detalle_agrupa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle_origen` (id_doc_venta_detalle_origen) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_moneda` (id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_almacen` (id_inv_almacen) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto_extra` (id_inv_producto_extra) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_propiedad` (id_inv_propiedad) → public.inv_propiedad (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_ubicacion` (id_inv_ubicacion) → public.inv_ubicacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_ren_equipo` (id_ren_equipo) → public.ren_equipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado_anticipo` (id_rh_empleado_anticipo) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado_entrega` (id_rh_empleado_entrega) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_tal_equipo` (id_tal_equipo) → public.tal_equipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `id_doc_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_pkey` (id)
Índices: idx_id_clb_membresia_adeudo (id_clb_membresia_adeudo); idx_id_doc_venta_encabezado (id_doc_venta_encabezado); doc_venta_detalle_pkey (id) UNIQUE.

#### public.doc_venta_detalle_agrupa (S1 fila 1066)
Columnas: id:bigint! D; descripcion:character varying; id_doc_venta_encabezado:bigint; codigo:character varying D; importe2:numeric D.
- FOREIGN KEY `id_doc_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_agrupa_pkey` (id)
Índices: doc_venta_detalle_agrupa_pkey (id) UNIQUE.

#### public.doc_venta_detalle_atributo (S1 fila 1068)
Columnas: id:bigint! D; id_doc_venta_detalle:bigint!; id_inv_atributo:bigint!; valor:numeric; texto:character varying.
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_atributo` (id_inv_atributo) → public.inv_atributo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_atributo_pkey` (id)
Índices: doc_venta_detalle_atributo_pkey (id) UNIQUE.

#### public.doc_venta_detalle_caracteristica (S1 fila 1070)
Columnas: id:bigint! D; id_doc_venta_detalle:bigint!; id_inv_caracteristica:bigint!.
- FOREIGN KEY `doc_venta_detalle_caracteristica_id_doc_venta_detalle_fkey` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_detalle_caracteristica_id_inv_caracteristica_fkey` (id_inv_caracteristica) → public.inv_caracteristica (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_caracteristica_pkey` (id)
Índices: doc_venta_detalle_caracteristica_pkey (id) UNIQUE.

#### public.doc_venta_detalle_componente (S1 fila 1072)
Columnas: id:bigint! D; id_doc_venta_detalle:bigint!; id_inv_producto:bigint!; id_fin_moneda:bigint!; cantidad:numeric; costo:numeric; tc:numeric.
- CHECK `doc_venta_detalle_componente_cantidad_check` (cantidad); expresión no reproducida
- FOREIGN KEY `doc_venta_detalle_componente_id_doc_venta_detalle_fkey` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_detalle_componente_id_fin_moneda_fkey` (id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_detalle_componente_id_inv_producto_fkey` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_componente_pkey` (id)
Índices: doc_venta_detalle_componente_pkey (id) UNIQUE.

#### public.doc_venta_detalle_concepto (S1 fila 1074)
Columnas: id:bigint! D; id_doc_venta_detalle:bigint; descripcion:character varying; importe:numeric D; id_inv_concepto:bigint.
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_concepto_pkey` (id)
Índices: doc_venta_detalle_concepto_pkey (id) UNIQUE.

#### public.doc_venta_detalle_division (S1 fila 1076)
Columnas: id:bigint! D; id_doc_venta_detalle:bigint!; id_inv_division_catalogo:bigint!.
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_division_catalogo` (id_inv_division_catalogo) → public.inv_division_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_division_pkey` (id)
Índices: doc_venta_detalle_division_pkey (id) UNIQUE.

#### public.doc_venta_detalle_etiqueta (S1 fila 1078)
Columnas: id:bigint! D; id_doc_venta_detalle:bigint!; descripcion:character varying.
- FOREIGN KEY `doc_venta_detalle_etiqueta_id_doc_venta_detalle_fkey` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_etiqueta_pkey` (id)
Índices: doc_venta_detalle_etiqueta_pkey (id) UNIQUE.

#### public.doc_venta_detalle_extra (S1 fila 1080)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint!; id_inv_producto:bigint!; cantidad:numeric!; precio:numeric!; descuento:numeric! D; descuento_general:numeric D; importe:numeric; observaciones:character varying; descripcion:character varying.
- FOREIGN KEY `id_doc_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_extra_pkey` (id)
Índices: doc_venta_detalle_extra_pkey (id) UNIQUE.

#### public.doc_venta_detalle_historia (S1 fila 1082)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint!; id_inv_producto:bigint!; cantidad:numeric D; precio:numeric D; observaciones:character varying; comanda:character varying; id_rh_empleado:bigint; id_doc_venta_historia_tipo:bigint; fecha:timestamp without time zone D.
- FOREIGN KEY `fk_id_doc_venta_historia_tipo` (id_doc_venta_historia_tipo) → public.doc_venta_historia_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `id_doc_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_historia_pkey` (id)
Índices: doc_venta_detalle_historia_pkey (id) UNIQUE.

#### public.doc_venta_detalle_impuesto (S1 fila 1084)
Columnas: id_doc_impuesto:bigint!; id_doc_venta_detalle:bigint!; importe:numeric(15,6)!; importe_original:numeric(15,6); descuento_general:numeric D; id:bigint! D.
- FOREIGN KEY `id_doc_impuesto` (id_doc_impuesto) → public.doc_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_doc_venta_detalle_impuesto` (id)
Índices: idx_id_doc_venta_detalle (id_doc_venta_detalle); pk_id_doc_venta_detalle_impuesto (id) UNIQUE.

#### public.doc_venta_detalle_impuesto_tmp (S1 fila 1086)
Columnas: id:bigint! D; id_doc_impuesto:bigint!; id_doc_venta_detalle:bigint!; importe:numeric(15,2)!; importe_original:numeric(15,2); descuento_general:numeric D.
- FOREIGN KEY `id_doc_impuesto` (id_doc_impuesto) → public.doc_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `id_doc_venta_detalle_tmp` (id_doc_venta_detalle) → public.doc_venta_detalle_tmp (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_impuesto_tmp_pkey` (id)
Índices: doc_venta_detalle_impuesto_tmp_pkey (id) UNIQUE.

#### public.doc_venta_detalle_ingrediente (S1 fila 1088)
Columnas: id_doc_venta_detalle:bigint!; id_inv_ingrediente_encabezado:bigint!; observacion:character varying; observaciones:character varying.
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_ingrediente_encabezado` (id_inv_ingrediente_encabezado) → public.inv_ingrediente_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION

#### public.doc_venta_detalle_prod (S1 fila 1089)
Columnas: id:bigint! D; id_rh_empleado:bigint; id_doc_venta_detalle:bigint; fecha:timestamp without time zone D; cantidad:numeric D; id_prd_lineas:bigint; id_doc_venta_detalle_prod:bigint; observaciones:character varying; liberado:numeric D.
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle_prod` (id_doc_venta_detalle_prod) → public.doc_venta_detalle_prod (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_prd_lineas` (id_prd_lineas) → public.prd_lineas (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_prod_pkey` (id)
Índices: doc_venta_detalle_prod_pkey (id) UNIQUE.

#### public.doc_venta_detalle_prod_calidad (S1 fila 1090)
Columnas: id:bigint! D; id_doc_venta_detalle_prod:bigint!; id_cal_checklist:bigint!; id_rh_empleado:bigint!; fecha:timestamp without time zone D; archivo:bytea; nombre:character varying; descripcion:character varying; id_doc_estatus:bigint.
- FOREIGN KEY `fk_id_cal_checklist` (id_cal_checklist) → public.cal_checklist (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle_prod` (id_doc_venta_detalle_prod) → public.doc_venta_detalle_prod (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_prod_calidad_pkey` (id)
Índices: doc_venta_detalle_prod_calidad_pkey (id) UNIQUE.

#### public.doc_venta_detalle_propiedad (S1 fila 1093)
Columnas: id:bigint! D; id_doc_venta_detalle:bigint!; id_doc_compra_detalle_propiedad:bigint; cantidad:numeric!; id_inv_producto_propiedad:bigint; entrega:timestamp without time zone D; devolucion:timestamp without time zone; id_inv_ingrediente_detalle:bigint; id_inv_stock_auxiliar:bigint; verifica:boolean D.
- FOREIGN KEY `fk_id_doc_compra_detalle_propiedad` (id_doc_compra_detalle_propiedad) → public.doc_compra_detalle_propiedad (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_ingrediente_detalle` (id_inv_ingrediente_detalle) → public.inv_ingrediente_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto_propiedad` (id_inv_producto_propiedad) → public.inv_producto_propiedad (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_stock_auxiliar` (id_inv_stock_auxiliar) → public.inv_stock_auxiliar (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_propiedad_pkey` (id)
Índices: doc_venta_detalle_propiedad_pkey (id) UNIQUE.

#### public.doc_venta_detalle_propuesta (S1 fila 1095)
Columnas: id:bigint! D; id_doc_venta_propuesta:bigint!; id_doc_venta_detalle:bigint!; titulo:character varying(500); orden:integer! D; incluir_en_propuesta:boolean! D; incluir_ficha_tecnica:boolean! D; descripcion_tecnica:jsonb; fecha_registro:timestamp without time zone! D; id_rh_empleado_registro:bigint; fecha_modificacion:timestamp without time zone; id_rh_empleado_modificacion:bigint.
- CHECK `ck_doc_venta_detalle_propuesta_descripcion` (descripcion_tecnica); expresión no reproducida
- CHECK `ck_doc_venta_detalle_propuesta_orden` (orden); expresión no reproducida
- FOREIGN KEY `doc_venta_detalle_propuesta_id_doc_venta_detalle_fkey` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_detalle_propuesta_id_doc_venta_propuesta_fkey` (id_doc_venta_propuesta) → public.doc_venta_propuesta (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_detalle_propuesta_id_rh_empleado_modificacion_fkey` (id_rh_empleado_modificacion) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_detalle_propuesta_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_propuesta_pkey` (id)
- UNIQUE `uq_doc_venta_detalle_propuesta_detalle` (id_doc_venta_detalle)
- UNIQUE `uq_doc_venta_detalle_propuesta_orden` (id_doc_venta_propuesta, orden)
Índices: ix_doc_venta_detalle_propuesta_propuesta (id_doc_venta_propuesta, orden); doc_venta_detalle_propuesta_pkey (id) UNIQUE; uq_doc_venta_detalle_propuesta_detalle (id_doc_venta_detalle) UNIQUE; uq_doc_venta_detalle_propuesta_orden (id_doc_venta_propuesta, orden) UNIQUE.

#### public.doc_venta_detalle_propuesta_especificacion (S1 fila 1096)
Columnas: id:bigint! D; id_doc_venta_detalle_propuesta:bigint!; seccion:character varying(200); campo:character varying(250)!; valor:text!; unidad:character varying(80); orden:integer! D; fecha_registro:timestamp without time zone! D; id_rh_empleado_registro:bigint; fecha_modificacion:timestamp without time zone; id_rh_empleado_modificacion:bigint.
- CHECK `ck_doc_venta_detalle_propuesta_especificacion_orden` (orden); expresión no reproducida
- FOREIGN KEY `doc_venta_detalle_propuesta_e_id_doc_venta_detalle_propues_fkey` (id_doc_venta_detalle_propuesta) → public.doc_venta_detalle_propuesta (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_detalle_propuesta_es_id_rh_empleado_modificacion_fkey` (id_rh_empleado_modificacion) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_detalle_propuesta_especi_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_propuesta_especificacion_pkey` (id)
Índices: ix_doc_venta_detalle_propuesta_especificacion_orden (id_doc_venta_detalle_propuesta, orden); doc_venta_detalle_propuesta_especificacion_pkey (id) UNIQUE; uq_doc_venta_detalle_propuesta_especificacion (id_doc_venta_detalle_propuesta, [expresión], campo) UNIQUE.

#### public.doc_venta_detalle_relacion (S1 fila 1099)
Columnas: id:bigint! D; id_doc_venta_detalle_origen:bigint; id_doc_venta_detalle_destino:bigint.
- FOREIGN KEY `doc_venta_detalle_relacion_id_doc_venta_detalle_destino_fkey` (id_doc_venta_detalle_destino) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_detalle_relacion_id_doc_venta_detalle_origen_fkey` (id_doc_venta_detalle_origen) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_relacion_pkey` (id)
Índices: doc_venta_detalle_relacion_pkey (id) UNIQUE.

#### public.doc_venta_detalle_tmp (S1 fila 1101)
Columnas: id:bigint! D; id_inv_producto:bigint!; cantidad:numeric(15,9)!; descuento:numeric(15,2)! D; precio:numeric(15,9)!; importe:numeric(15,2); codigo:character varying; observaciones:character varying; descripcion:character varying; id_inv_producto_extra:bigint; despachado:boolean D; liberado:boolean D; conteo:integer! D; cuenta:character varying; descuento_general:numeric D; comanda:character varying; hora:timestamp without time zone D; tc:numeric D; ped_numero:character varying; ped_fecha:date; ped_aduana:character varying; id_rh_empleado:bigint; id_doc_venta_detalle_agrupa:bigint; id_doc_tipo_conversion:bigint; eliminar:boolean D; id_doc_venta_detalle:bigint; agrupadora:boolean D; id_clb_membresia_adeudo:bigint; fecha_vencimiento:date; id_rh_empleado_anticipo:bigint; id_clb_membresia_contacto_anticipo:bigint.
- FOREIGN KEY `fk_id_clb_membresia_contacto_anticipo` (id_clb_membresia_contacto_anticipo) → public.clb_membresia_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo_conversion` (id_doc_tipo_conversion) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle_agrupa` (id_doc_venta_detalle_agrupa) → public.doc_venta_detalle_agrupa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto_extra` (id_inv_producto_extra) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado_anticipo` (id_rh_empleado_anticipo) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_detalle_tmp_pkey` (id)
Índices: doc_venta_detalle_tmp_pkey (id) UNIQUE.

#### public.doc_venta_encabezado (S1 fila 1103)
Columnas: id:bigint!; id_cliente:bigint!; id_doc_tipo:bigint!; fecha:timestamp without time zone!; dias:integer! D; observaciones:character varying D; domicilio:character varying(255) D; referencia:character varying(255)! D; folio:bigint; id_doc_venta_referencia:bigint; folio_referencia:bigint; id_doc_estatus:bigint! D; id_inv_almacen:bigint; id_rh_empleado:bigint!; hora_inicio:time without time zone; hora_fin:time without time zone; id_con_poliza_encabezado:bigint; id_cliente_sucursal:bigint; descuento:numeric D; id_prd_lineas:bigint; id_doc_mesa:bigint; cantidad:integer; id_cliente_domicilio:bigint; propina:numeric D; divide:boolean! D; id_pe_alumno:bigint; id_doc_corte_caja:bigint; id_fin_moneda:bigint! D; tc_general:numeric D; comentarios:character varying; id_doc_estatus2:bigint; id_doc_venta_extra:bigint; id_doc_tipo_comprobante_sat:bigint; motivodescuento:character varying; id_inv_promocion:bigint; ordencompra:character varying! D; id_cliente_banco:bigint; id_doc_cobro:bigint; id_doc_cobro_tipo:bigint; parcialidad:boolean D; puertoexporta:character varying; puertodescarga:character varying; viaembarque:character varying; transportista:character varying; termimoventa:character varying; terminopago:character varying; observacion_a:character varying; observacion_b:character varying; extra:character varying; id_doc_venta_encabezado:bigint; id_pe_inscripcion:bigint; id_cliente_contacto:bigint; id_hos_paciente:bigint; id_hos_admision:bigint; id_doc_venta_referencia2:bigint; id_clb_membresia:bigint; deducible:numeric! D; coaseguro:numeric! D; otros:numeric! D; id_hot_admision:bigint; correo:character varying; id_crm_proyecto:bigint; id_crm_proyecto_tarea:bigint; id_crm_contacto:bigint; id_doc_tipo_clasifica:bigint D; plazo:numeric D; id_periodicidad:bigint; id_cliente_potencial:bigint; id_rh_empleado2:bigint; numerico1:numeric D; numerico2:numeric D; numerico3:numeric D; numerico4:numeric D; fecha_entrega:date; id_doc_venta_afecta:bigint; id_crm_oportunidad:bigint; afecta_stock:boolean D; id_cc_lista:bigint; facturable:boolean D; id_sys_usuario_domicilio:bigint; id_cliente_sunat:bigint; id_doc_venta_clasificador:bigint; afectacion:date D; clue:character varying D; domicilio_entrega:text D; id_cliente_domicilio_sucursal:bigint; recepcion_observacion:text D; recepcion_folio:character varying D; recepcion_fecha:date; destinatario_nombre:character varying; destinatario_calle:character varying; destinatario_numeroexterior:character varying; destinatario_estado:character varying; destinatario_pais:character varying; destinatario_codigopostal:character varying; stripe_pago:jsonb; id_tal_equipo:bigint.
- FOREIGN KEY `doc_venta_encabezado_id_cliente_domicilio_sucursal_fkey` (id_cliente_domicilio_sucursal) → public.cliente_domicilio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_encabezado_id_cliente_sunat_fkey` (id_cliente_sunat) → public.cliente_sunat (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_encabezado_id_doc_venta_clasificador_fkey` (id_doc_venta_clasificador) → public.doc_venta_clasificador (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_encabezado_id_sys_usuario_domicilio_fkey` (id_sys_usuario_domicilio) → public.sys_usuario_domicilio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_encabezado_id_tal_equipo_fkey` (id_tal_equipo) → public.tal_equipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cc_lista` (id_cc_lista) → public.cc_lista (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_clb_membresia` (id_clb_membresia) → public.clb_membresia (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_banco` (id_cliente_banco) → public.cliente_banco (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_contacto` (id_cliente_contacto) → public.cliente_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_domicilio` (id_cliente_domicilio) → public.cliente_domicilio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_potencial` (id_cliente_potencial) → public.cliente_potencial (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_sucursal` (id_cliente_sucursal) → public.cliente_sucursal (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_poliza_encabezado` (id_con_poliza_encabezado) → public.con_poliza_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_contacto` (id_crm_contacto) → public.crm_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_oportunidad` (id_crm_oportunidad) → public.crm_oportunidad (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_proyecto` (id_crm_proyecto) → public.crm_proyecto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_proyecto_tarea` (id_crm_proyecto_tarea) → public.crm_proyecto_tarea (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_cobro_tipo` (id_doc_cobro_tipo) → public.doc_cobro_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_corte_caja` (id_doc_corte_caja) → public.doc_corte_caja (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus2` (id_doc_estatus2) → public.doc_estatus2 (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_mesa` (id_doc_mesa) → public.doc_mesa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo_clasifica` (id_doc_tipo_clasifica) → public.doc_tipo_clasifica (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo_comprobante_sat` (id_doc_tipo_comprobante_sat) → public.doc_tipo_comprobante_sat (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_afecta` (id_doc_venta_afecta) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_referencia) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado2` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_extra` (id_doc_venta_extra) → public.doc_venta_extra (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_referencia2` (id_doc_venta_referencia2) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_moneda` (id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hot_admision` (id_hot_admision) → public.hot_admision (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_almacen` (id_inv_almacen) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_promocion` (id_inv_promocion) → public.inv_promocion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_pe_inscripcion` (id_pe_inscripcion) → public.pe_inscripcion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_periodicidad` (id_periodicidad) → public.periodicidad (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_prd_lineas` (id_prd_lineas) → public.prd_lineas (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado2` (id_rh_empleado2) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `pk_id_doc_cobro` (id_doc_cobro) → public.doc_cobro (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_encabezado_pkey` (id)
- UNIQUE `uk_id_doc_venta_afecta` (id_doc_venta_afecta)
Índices: doc_venta_encabezado_pkey (id) UNIQUE; uk_id_doc_venta_afecta (id_doc_venta_afecta) UNIQUE.

#### public.doc_venta_encabezado_anticipo (S1 fila 1104)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint!; id_doc_venta_encabezado_anticipo:bigint!.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado_anticipo` (id_doc_venta_encabezado_anticipo) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_encabezado_anticipo_pkey` (id)
Índices: doc_venta_encabezado_anticipo_pkey (id) UNIQUE.

#### public.doc_venta_encabezado_cdr (S1 fila 1106)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint!; firma:xml.
- FOREIGN KEY `doc_venta_encabezado_cdr_id_doc_venta_encabezado_fkey` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_encabezado_cdr_pkey` (id)
Índices: doc_venta_encabezado_cdr_pkey (id) UNIQUE.

#### public.doc_venta_encabezado_extra (S1 fila 1108)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint!; texto01:character varying; numero01:numeric D; fecha_entrega:date; fecha_devolucion:date; id_doc_venta_metodopago:bigint; id_sat_usocfdi:bigint D; anticipo:boolean D; id_sat_tipo_operacion:bigint; id_sat_tipo_comite:bigint; id_sat_tipo_ambito:bigint; ine_contabilidad:character varying; id_sat_tipo_relacion:bigint; id_doc_venta_relacion:bigint; id_sat_aduana_tipo_operacion:bigint; id_sat_aduana_pedimento:bigint; id_sat_aduana_certificado:bigint; id_sat_aduana_motivotraslado:bigint; num_certificado_origen:character varying; num_exportador_confiable:character varying; id_sat_terminos_internacionales:bigint; id_sat_aduana_subdivision:bigint; id_crm_prioridad:bigint; informacion1:text; confirmacion:character varying; id_sat_periodicidad:bigint; id_sat_meses:bigint; id_con_periodo:bigint.
- FOREIGN KEY `doc_venta_encabezado_extra_id_con_periodo_fkey` (id_con_periodo) → public.con_periodo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_encabezado_extra_id_sat_meses_fkey` (id_sat_meses) → public.sat_meses (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_encabezado_extra_id_sat_periodicidad_fkey` (id_sat_periodicidad) → public.sat_periodicidad (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_prioridad` (id_crm_prioridad) → public.crm_prioridad (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_metodopago` (id_doc_venta_metodopago) → public.doc_venta_metodopago (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_relacion` (id_doc_venta_relacion) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_aduana_certificado` (id_sat_aduana_certificado) → public.sat_aduana_certificado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_aduana_motivotraslado` (id_sat_aduana_motivotraslado) → public.sat_aduana_motivotraslado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_aduana_pedimento` (id_sat_aduana_pedimento) → public.sat_aduana_pedimento (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_aduana_subdivision` (id_sat_aduana_subdivision) → public.sat_aduana_subdivision (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_aduana_tipo_operacion` (id_sat_aduana_tipo_operacion) → public.sat_aduana_tipo_operacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_terminos_internacionales` (id_sat_terminos_internacionales) → public.sat_terminos_internacionales (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_tipo_ambito` (id_sat_tipo_ambito) → public.sat_tipo_ambito (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_tipo_comite` (id_sat_tipo_comite) → public.sat_tipo_comite (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_tipo_operacion` (id_sat_tipo_operacion) → public.sat_tipo_operacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_tipo_relacion` (id_sat_tipo_relacion) → public.sat_tipo_relacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_usocfdi` (id_sat_usocfdi) → public.sat_usocfdi (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_encabezado_extra_pkey` (id)
- UNIQUE `uq_doc_venta_encabezado` (id_doc_venta_encabezado)
Índices: doc_venta_encabezado_extra_pkey (id) UNIQUE; uq_doc_venta_encabezado (id_doc_venta_encabezado) UNIQUE.

#### public.doc_venta_encabezado_extra_relacion (S1 fila 1110)
Columnas: id:bigint! D; id_doc_venta_encabezado_extra:bigint!; id_doc_venta_encabezado:bigint!; id_sat_tipo_relacion:bigint.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado_extra` (id_doc_venta_encabezado_extra) → public.doc_venta_encabezado_extra (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_tipo_relacion` (id_sat_tipo_relacion) → public.sat_tipo_relacion (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_encabezado_extra_relacion_pkey` (id)
- UNIQUE `doc_venta_encabezado_extra_re_id_doc_venta_encabezado_extra_key` (id_doc_venta_encabezado_extra, id_doc_venta_encabezado)
Índices: doc_venta_encabezado_extra_re_id_doc_venta_encabezado_extra_key (id_doc_venta_encabezado_extra, id_doc_venta_encabezado) UNIQUE; doc_venta_encabezado_extra_relacion_pkey (id) UNIQUE.

#### public.doc_venta_encabezado_imagen (S1 fila 1112)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint; nombre:character varying; archivo:bytea; descripcion:character varying; tumbnail:bytea.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_encabezado_imagen_pkey` (id)
Índices: doc_venta_encabezado_imagen_pkey (id) UNIQUE.

#### public.doc_venta_encabezado_leyenda (S1 fila 1114)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint!; fiscal_disposicion:character varying; fiscal_norma:character varying; fiscal_leyenda:character varying.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_encabezado_leyenda_pkey` (id)
Índices: doc_venta_encabezado_leyenda_pkey (id) UNIQUE.

#### public.doc_venta_encabezado_relacion (S1 fila 1116)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint!; id_tal_tipo:bigint; id_ren_admision:bigint.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_ren_admision` (id_ren_admision) → public.ren_admision (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_tal_tipo` (id_tal_tipo) → public.tal_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_encabezado_relacion_pkey` (id)
Índices: doc_venta_encabezado_relacion_pkey (id) UNIQUE.

#### public.doc_venta_encabezado_sat (S1 fila 1118)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint!; cadena:character varying; archivo:bytea; sello:character varying; certificado:character varying; uuid:character varying; sellocfd:character varying; nocertificadosat:character varying; sellosat:character varying; fechatimbrado:timestamp without time zone; acuse:character varying; version:character varying; cadenasat:character varying; acuse_cancela:text; estatus_cancela:character varying; rfc_proveedor:character varying; fecha_cancela:timestamp without time zone; sunat_firma:xml; estatus_cancelacion:character varying; estado_documento:character varying; fecha_consulta:character varying.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_doc_venta_encabezado_sat` (id)
- UNIQUE `uq_doc_venta_encabezado_sat_uuid` (uuid)
- UNIQUE `uq_doc_venta_encabezado_sat_uuid_folio` (uuid, id_doc_venta_encabezado)
Índices: pk_id_doc_venta_encabezado_sat (id) UNIQUE; uq_doc_venta_encabezado_sat_uuid (uuid) UNIQUE; uq_doc_venta_encabezado_sat_uuid_folio (uuid, id_doc_venta_encabezado) UNIQUE.

#### public.doc_venta_encabezado_var (S1 fila 1120)
Columnas: id:bigint! D; id_doc_venta_variable:bigint; id_doc_venta_encabezado:bigint; valor:character varying D; numerico:numeric; fecha:date; observaciones:character varying; id_doc_venta_variable_opciones:bigint.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_variable` (id_doc_venta_variable) → public.doc_venta_variable (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_variable_opciones` (id_doc_venta_variable_opciones) → public.doc_venta_variable_opciones (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_encabezado_var_pkey` (id)
Índices: doc_venta_encabezado_var_pkey (id) UNIQUE.

#### public.doc_venta_estatus (S1 fila 1122)
Columnas: id_doc_venta_encabezado:bigint!; id_doc_estatus:bigint! D; id_rh_empleado:bigint; fecha:timestamp without time zone! D; descripcion:character varying; referencia:character varying; id:bigint! D; id_doc_estatus_causa:bigint; id_con_poliza_encabezado:bigint; id_fin_movimiento_venta_referencia:bigint; imagen:bytea; firma:bytea; id_cliente:bigint.
- CHECK `doc_venta_estatus_responsable_chk` (id_rh_empleado, id_cliente); expresión no reproducida
- FOREIGN KEY `doc_venta_estatus_id_cliente_fkey` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_poliza_encabezado` (id_con_poliza_encabezado) → public.con_poliza_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus_causa` (id_doc_estatus_causa) → public.doc_estatus_causa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_movimiento_venta_referencia` (id_fin_movimiento_venta_referencia) → public.fin_movimiento_venta_referencia (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_estatus_pkey` (id)
Índices: idx_doc_venta_estatus_id_doc_venta_encabezado (id_doc_venta_encabezado); doc_venta_estatus_pkey (id) UNIQUE.

#### public.doc_venta_estatus_calidad (S1 fila 1123)
Columnas: id:bigint! D; id_rh_empleado:bigint!; id_doc_estatus:bigint!; id_doc_venta_detalle:bigint!; id_inv_stock_auxiliar:bigint; id_cal_checklist:bigint!; descripcion:character varying; fecha:timestamp without time zone D.
- FOREIGN KEY `fk_id_cal_checklist` (id_cal_checklist) → public.cal_checklist (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_stock_auxiliar` (id_inv_stock_auxiliar) → public.inv_stock_auxiliar (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_estatus_calidad_pkey` (id)
Índices: doc_venta_estatus_calidad_pkey (id) UNIQUE.

#### public.doc_venta_estatus_calidad_archivo (S1 fila 1124)
Columnas: id:bigint! D; id_doc_venta_estatus_calidad:bigint!; archivo:bytea; observaciones:text; nombre:character varying; tumbnail:bytea.
- FOREIGN KEY `fk_id_doc_venta_estatus_calidad` (id_doc_venta_estatus_calidad) → public.doc_venta_estatus_calidad (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_estatus_calidad_archivo_pkey` (id)
Índices: doc_venta_estatus_calidad_archivo_pkey (id) UNIQUE.

#### public.doc_venta_evento (S1 fila 1128)
Columnas: id:bigint! D; fecha_registro:timestamp without time zone D; id_rh_empleado:bigint!; id_doc_venta_encabezado:bigint!; evento:text; observaciones:text.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_evento_pkey` (id)
Índices: doc_venta_evento_pkey (id) UNIQUE.

#### public.doc_venta_extra (S1 fila 1130)
Columnas: id:bigint! D; descripcion:character varying.
- PRIMARY KEY `pk_id_doc_venta_extra` (id)
- UNIQUE `uq_descripcion_doc_venta_extra` (descripcion)
Índices: pk_id_doc_venta_extra (id) UNIQUE; uq_descripcion_doc_venta_extra (descripcion) UNIQUE.

#### public.doc_venta_gastos (S1 fila 1132)
Columnas: id:bigint! D; id_doc_venta_gastos_catalogo:bigint; id_doc_venta_encabezado:bigint; importe:numeric D; prorrateo:boolean D.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_gastos_catalogo` (id_doc_venta_gastos_catalogo) → public.doc_venta_gastos_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_gastos_pkey` (id)
Índices: doc_venta_gastos_pkey (id) UNIQUE.

#### public.doc_venta_gastos_archivo (S1 fila 1133)
Columnas: id:bigint! D; id_doc_venta_gastos:bigint; archivo:bytea; nombre:character varying.
- FOREIGN KEY `fk_id_doc_venta_gastos` (id_doc_venta_gastos) → public.doc_venta_gastos (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_gastos_archivo_pkey` (id)
Índices: doc_venta_gastos_archivo_pkey (id) UNIQUE.

#### public.doc_venta_gastos_catalogo (S1 fila 1135)
Columnas: id:bigint! D; descripcion:character varying.
- PRIMARY KEY `pk_id_doc_venta_gastos` (id)
Índices: pk_id_doc_venta_gastos (id) UNIQUE.

#### public.doc_venta_historia_tipo (S1 fila 1138)
Columnas: id:bigint! D; descripcion:character varying.
- PRIMARY KEY `doc_venta_historia_tipo_pkey` (id)
Índices: doc_venta_historia_tipo_pkey (id) UNIQUE.

#### public.doc_venta_informacion (S1 fila 1140)
Columnas: id:bigint! D; correo:character varying; nombre:character varying; telefono:character varying.
- PRIMARY KEY `pk_id_doc_venta_informacion` (id)
- UNIQUE `uq_correo_doc_venta_informacion` (correo)
- UNIQUE `uq_nombre_doc_venta_informacion` (nombre)
Índices: pk_id_doc_venta_informacion (id) UNIQUE; uq_correo_doc_venta_informacion (correo) UNIQUE; uq_nombre_doc_venta_informacion (nombre) UNIQUE.

#### public.doc_venta_informacion_detalle (S1 fila 1141)
Columnas: id:bigint! D; id_doc_venta_informacion:bigint!; id_doc_venta_encabezado:bigint!; fecha:timestamp without time zone!.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_informacion` (id_doc_venta_informacion) → public.doc_venta_informacion (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_doc_venta_informacion_detalle` (id)
Índices: pk_id_doc_venta_informacion_detalle (id) UNIQUE.

#### public.doc_venta_metodopago (S1 fila 1144)
Columnas: id:bigint!; descripcion:character varying; codigo:character varying; activo:boolean D.
- PRIMARY KEY `doc_venta_metodopago_pkey` (id)
Índices: doc_venta_metodopago_pkey (id) UNIQUE.

#### public.doc_venta_pago (S1 fila 1145)
Columnas: id_doc_venta_encabezado:bigint!; referencia:character varying(50)!; fecha:date!; importe:numeric(15,5)!; id_doc_cobro:bigint!.
- FOREIGN KEY `fk_id_doc_cobro` (id_doc_cobro) → public.doc_cobro (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION

#### public.doc_venta_periodicidad (S1 fila 1146)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint!; referencia:character varying D; fecha:date!; importe:numeric!; id_doc_cobro:bigint!; pago:date.
- FOREIGN KEY `fk_id_doc_cobro` (id_doc_cobro) → public.doc_cobro (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_periodicidad_pkey` (id)
Índices: doc_venta_periodicidad_pkey (id) UNIQUE.

#### public.doc_venta_programacion (S1 fila 1148)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint!; id_rh_empleado:bigint!; id_prd_proceso:bigint! D; fecha:date; descripcion:text.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_prd_proceso` (id_prd_proceso) → public.prd_proceso (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_programacion_pkey` (id)
Índices: doc_venta_programacion_pkey (id) UNIQUE.

#### public.doc_venta_propiedad (S1 fila 1150)
Columnas: id:bigint! D; descripcion:character varying.
- PRIMARY KEY `doc_venta_propiedad_pkey` (id)
Índices: doc_venta_propiedad_pkey (id) UNIQUE.

#### public.doc_venta_propiedad_detalle (S1 fila 1151)
Columnas: id:bigint! D; id_rh_empleado:bigint; id_doc_venta_encabezado:bigint!; id_doc_venta_propiedad:bigint!; registro:timestamp without time zone D; fecha:date; valor:numeric; comentario:text.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_propiedad_detalle_pkey` (id)
Índices: doc_venta_propiedad_detalle_pkey (id) UNIQUE.

#### public.doc_venta_propuesta (S1 fila 1154)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint!; id_doc_venta_propuesta_plantilla:bigint; tipo:character varying(30)! D; titulo:character varying(500); asunto:character varying(500); revision_actual:integer! D; fecha_emision:timestamp without time zone; fecha_vigencia:date; id_rh_empleado_responsable:bigint; observaciones:text; requiere_nueva_revision:boolean! D; version:integer! D; fecha_registro:timestamp without time zone! D; id_rh_empleado_registro:bigint; fecha_modificacion:timestamp without time zone; id_rh_empleado_modificacion:bigint.
- CHECK `ck_doc_venta_propuesta_revision` (revision_actual); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_tipo` (tipo); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_version` (version); expresión no reproducida
- FOREIGN KEY `doc_venta_propuesta_id_doc_venta_encabezado_fkey` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_id_doc_venta_propuesta_plantilla_fkey` (id_doc_venta_propuesta_plantilla) → public.doc_venta_propuesta_plantilla (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_id_rh_empleado_modificacion_fkey` (id_rh_empleado_modificacion) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_id_rh_empleado_responsable_fkey` (id_rh_empleado_responsable) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_propuesta_pkey` (id)
- UNIQUE `uq_doc_venta_propuesta_encabezado` (id_doc_venta_encabezado)
Índices: doc_venta_propuesta_pkey (id) UNIQUE; uq_doc_venta_propuesta_encabezado (id_doc_venta_encabezado) UNIQUE.

#### public.doc_venta_propuesta_archivo (S1 fila 1155)
Columnas: id:bigint! D; id_doc_venta_propuesta:bigint!; id_doc_venta_detalle:bigint; id_doc_venta_propuesta_version:bigint; tipo:character varying(30)!; nombre_archivo:character varying(500)!; mime_type:character varying(150)!; extension:character varying(30); tamanio_bytes:bigint!; archivo:bytea!; hash_archivo:character varying(128); orden:integer! D; visible_en_pdf:boolean! D; activo:boolean! D; fecha_registro:timestamp without time zone! D; id_rh_empleado_registro:bigint; fecha_modificacion:timestamp without time zone; id_rh_empleado_modificacion:bigint; id_doc_venta_propuesta_seccion:bigint; pie_imagen:character varying(500).
- CHECK `ck_doc_venta_propuesta_archivo_orden` (orden); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_archivo_pdf_detalle` (tipo, id_doc_venta_detalle); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_archivo_pdf_hash` (tipo, hash_archivo); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_archivo_pdf_mime` (tipo, mime_type); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_archivo_pdf_sin_seccion` (tipo, id_doc_venta_propuesta_seccion); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_archivo_pdf_version` (tipo, id_doc_venta_propuesta_version); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_archivo_tamanio` (tamanio_bytes, archivo); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_archivo_tipo` (tipo); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_archivo_ubicacion_unica` (id_doc_venta_detalle, id_doc_venta_propuesta_seccion); expresión no reproducida
- FOREIGN KEY `doc_venta_propuesta_archivo_id_doc_venta_detalle_fkey` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE SET NULL, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_archivo_id_doc_venta_propuesta_fkey` (id_doc_venta_propuesta) → public.doc_venta_propuesta (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_archivo_id_doc_venta_propuesta_seccion_fkey` (id_doc_venta_propuesta_seccion) → public.doc_venta_propuesta_seccion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_archivo_id_doc_venta_propuesta_version_fkey` (id_doc_venta_propuesta_version) → public.doc_venta_propuesta_version (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_archivo_id_rh_empleado_modificacion_fkey` (id_rh_empleado_modificacion) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_archivo_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_propuesta_archivo_pkey` (id)
Índices: ix_doc_venta_propuesta_archivo (id_doc_venta_propuesta, orden) parcial; ix_doc_venta_propuesta_archivo_detalle (id_doc_venta_detalle) parcial; ix_doc_venta_propuesta_archivo_seccion (id_doc_venta_propuesta_seccion, orden) parcial; ix_doc_venta_propuesta_archivo_version (id_doc_venta_propuesta_version) parcial; doc_venta_propuesta_archivo_pkey (id) UNIQUE; uq_doc_venta_propuesta_archivo_pdf_version (id_doc_venta_propuesta_version) UNIQUE parcial.

#### public.doc_venta_propuesta_condicion_pago (S1 fila 1157)
Columnas: id:bigint! D; id_doc_venta_propuesta:bigint!; descripcion:character varying(500)!; porcentaje:numeric(7,4); importe:numeric(18,6); orden:integer!; observaciones:text; fecha_registro:timestamp without time zone! D; id_rh_empleado_registro:bigint; fecha_modificacion:timestamp without time zone; id_rh_empleado_modificacion:bigint.
- CHECK `ck_doc_venta_propuesta_condicion_pago_importe` (importe); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_condicion_pago_orden` (orden); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_condicion_pago_porcentaje` (porcentaje); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_condicion_pago_valor` (porcentaje, importe); expresión no reproducida
- FOREIGN KEY `doc_venta_propuesta_condicion__id_rh_empleado_modificacion_fkey` (id_rh_empleado_modificacion) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_condicion_pago_id_doc_venta_propuesta_fkey` (id_doc_venta_propuesta) → public.doc_venta_propuesta (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_condicion_pago_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_propuesta_condicion_pago_pkey` (id)
- UNIQUE `uq_doc_venta_propuesta_condicion_pago_orden` (id_doc_venta_propuesta, orden)
Índices: ix_doc_venta_propuesta_condicion_pago (id_doc_venta_propuesta, orden); doc_venta_propuesta_condicion_pago_pkey (id) UNIQUE; uq_doc_venta_propuesta_condicion_pago_orden (id_doc_venta_propuesta, orden) UNIQUE.

#### public.doc_venta_propuesta_doc_tipo (S1 fila 1159)
Columnas: id:bigint! D; id_doc_tipo:bigint!; activo:boolean! D; fecha_registro:timestamp without time zone! D; id_rh_empleado_registro:bigint; fecha_modificacion:timestamp without time zone; id_rh_empleado_modificacion:bigint.
- FOREIGN KEY `doc_venta_propuesta_doc_tipo_id_doc_tipo_fkey` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_doc_tipo_id_rh_empleado_modificacion_fkey` (id_rh_empleado_modificacion) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_doc_tipo_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_propuesta_doc_tipo_pkey` (id)
- UNIQUE `uq_doc_venta_propuesta_doc_tipo` (id_doc_tipo)
Índices: doc_venta_propuesta_doc_tipo_pkey (id) UNIQUE; uq_doc_venta_propuesta_doc_tipo (id_doc_tipo) UNIQUE.

#### public.doc_venta_propuesta_plantilla (S1 fila 1162)
Columnas: id:bigint! D; codigo:character varying(80)!; descripcion:character varying(300)!; activo:boolean! D; contenido_configuracion:jsonb! D; fecha_registro:timestamp without time zone! D; id_rh_empleado_registro:bigint; fecha_modificacion:timestamp without time zone; id_rh_empleado_modificacion:bigint.
- CHECK `ck_doc_venta_propuesta_plantilla_configuracion` (contenido_configuracion); expresión no reproducida
- FOREIGN KEY `doc_venta_propuesta_plantilla_id_rh_empleado_modificacion_fkey` (id_rh_empleado_modificacion) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_plantilla_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_propuesta_plantilla_pkey` (id)
- UNIQUE `uq_doc_venta_propuesta_plantilla_codigo` (codigo)
Índices: doc_venta_propuesta_plantilla_pkey (id) UNIQUE; uq_doc_venta_propuesta_plantilla_codigo (codigo) UNIQUE.

#### public.doc_venta_propuesta_plantilla_seccion (S1 fila 1164)
Columnas: id:bigint! D; id_doc_venta_propuesta_plantilla:bigint!; codigo:character varying(60)!; titulo:character varying(300)!; orden:integer!; visible:boolean! D; obligatorio:boolean! D; contenido_base:jsonb; fecha_registro:timestamp without time zone! D; id_rh_empleado_registro:bigint; fecha_modificacion:timestamp without time zone; id_rh_empleado_modificacion:bigint.
- CHECK `ck_doc_venta_propuesta_plantilla_seccion_contenido` (contenido_base); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_plantilla_seccion_orden` (orden); expresión no reproducida
- FOREIGN KEY `doc_venta_propuesta_plantilla__id_rh_empleado_modificacion_fkey` (id_rh_empleado_modificacion) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_plantilla_id_doc_venta_propuesta_plant_fkey` (id_doc_venta_propuesta_plantilla) → public.doc_venta_propuesta_plantilla (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_plantilla_secc_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_propuesta_plantilla_seccion_pkey` (id)
- UNIQUE `uq_doc_venta_propuesta_plantilla_seccion_codigo` (id_doc_venta_propuesta_plantilla, codigo)
- UNIQUE `uq_doc_venta_propuesta_plantilla_seccion_orden` (id_doc_venta_propuesta_plantilla, orden)
Índices: ix_doc_venta_propuesta_plantilla_seccion (id_doc_venta_propuesta_plantilla, orden); doc_venta_propuesta_plantilla_seccion_pkey (id) UNIQUE; uq_doc_venta_propuesta_plantilla_seccion_codigo (id_doc_venta_propuesta_plantilla, codigo) UNIQUE; uq_doc_venta_propuesta_plantilla_seccion_orden (id_doc_venta_propuesta_plantilla, orden) UNIQUE.

#### public.doc_venta_propuesta_seccion (S1 fila 1166)
Columnas: id:bigint! D; id_doc_venta_propuesta:bigint!; codigo:character varying(60)!; titulo:character varying(300)!; orden:integer!; visible:boolean! D; obligatorio:boolean! D; contenido:jsonb; fecha_registro:timestamp without time zone! D; id_rh_empleado_registro:bigint; fecha_modificacion:timestamp without time zone; id_rh_empleado_modificacion:bigint.
- CHECK `ck_doc_venta_propuesta_seccion_contenido` (contenido); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_seccion_orden` (orden); expresión no reproducida
- FOREIGN KEY `doc_venta_propuesta_seccion_id_doc_venta_propuesta_fkey` (id_doc_venta_propuesta) → public.doc_venta_propuesta (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_seccion_id_rh_empleado_modificacion_fkey` (id_rh_empleado_modificacion) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_seccion_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_propuesta_seccion_pkey` (id)
- UNIQUE `uq_doc_venta_propuesta_seccion_codigo` (id_doc_venta_propuesta, codigo)
- UNIQUE `uq_doc_venta_propuesta_seccion_orden` (id_doc_venta_propuesta, orden)
Índices: ix_doc_venta_propuesta_seccion (id_doc_venta_propuesta, orden); doc_venta_propuesta_seccion_pkey (id) UNIQUE; uq_doc_venta_propuesta_seccion_codigo (id_doc_venta_propuesta, codigo) UNIQUE; uq_doc_venta_propuesta_seccion_orden (id_doc_venta_propuesta, orden) UNIQUE.

#### public.doc_venta_propuesta_version (S1 fila 1168)
Columnas: id:bigint! D; id_doc_venta_propuesta:bigint!; revision:integer!; fecha_emision:timestamp without time zone! D; id_rh_empleado_emision:bigint!; snapshot:jsonb!; hash_documento:character varying(128)!.
- CHECK `ck_doc_venta_propuesta_version_hash` (hash_documento); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_version_revision` (revision); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_version_snapshot` (snapshot); expresión no reproducida
- FOREIGN KEY `doc_venta_propuesta_version_id_doc_venta_propuesta_fkey` (id_doc_venta_propuesta) → public.doc_venta_propuesta (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_version_id_rh_empleado_emision_fkey` (id_rh_empleado_emision) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_propuesta_version_pkey` (id)
- UNIQUE `uq_doc_venta_propuesta_version_revision` (id_doc_venta_propuesta, revision)
Índices: ix_doc_venta_propuesta_version (id_doc_venta_propuesta, revision); doc_venta_propuesta_version_pkey (id) UNIQUE; uq_doc_venta_propuesta_version_revision (id_doc_venta_propuesta, revision) UNIQUE.

#### public.doc_venta_propuesta_version_envio (S1 fila 1169)
Columnas: id:bigint! D; id_doc_venta_propuesta_version:bigint!; fecha_envio:timestamp without time zone! D; id_rh_empleado_envio:bigint!; medio_envio:character varying(30)!; destinatarios:jsonb; exitoso:boolean! D; respuesta:text.
- CHECK `ck_doc_venta_propuesta_version_envio_destinatarios` (destinatarios); expresión no reproducida
- CHECK `ck_doc_venta_propuesta_version_envio_medio` (medio_envio); expresión no reproducida
- FOREIGN KEY `doc_venta_propuesta_version_e_id_doc_venta_propuesta_versi_fkey` (id_doc_venta_propuesta_version) → public.doc_venta_propuesta_version (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_propuesta_version_envio_id_rh_empleado_envio_fkey` (id_rh_empleado_envio) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_propuesta_version_envio_pkey` (id)
Índices: ix_doc_venta_propuesta_version_envio (id_doc_venta_propuesta_version, fecha_envio); doc_venta_propuesta_version_envio_pkey (id) UNIQUE.

#### public.doc_venta_punto (S1 fila 1172)
Columnas: id:bigint! D; id_doc_venta_detalle:bigint!; codigo:character varying; id_inv_producto:bigint!; puntos:numeric D.
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_punto_pkey` (id)
- UNIQUE `uq_doc_venta_punto_codigo` (codigo)
Índices: doc_venta_punto_pkey (id) UNIQUE; uq_doc_venta_punto_codigo (codigo) UNIQUE.

#### public.doc_venta_punto_detalle (S1 fila 1173)
Columnas: id:bigint! D; id_doc_venta_punto:bigint!; id_rh_empleado:bigint!; fecha:timestamp without time zone D; puntos:numeric!.
- FOREIGN KEY `fk_id_doc_venta_punto` (id_doc_venta_punto) → public.doc_venta_punto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_punto_detalle_pkey` (id)
Índices: doc_venta_punto_detalle_pkey (id) UNIQUE.

#### public.doc_venta_recarga (S1 fila 1176)
Columnas: id:bigint! D; id_clb_membresia_contacto:bigint!; id_doc_venta_detalle:bigint!; puntos:numeric D.
- FOREIGN KEY `fk_id_clb_membresia_contacto` (id_clb_membresia_contacto) → public.clb_membresia_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_recarga_pkey` (id)
Índices: doc_venta_recarga_pkey (id) UNIQUE.

#### public.doc_venta_recarga_detalle (S1 fila 1177)
Columnas: id:bigint! D; id_doc_venta_recarga:bigint!; fecha:timestamp without time zone D; consumo:numeric D; observacion:character varying.
- FOREIGN KEY `fk_id_doc_venta_recarga` (id_doc_venta_recarga) → public.doc_venta_recarga (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_recarga_detalle_pkey` (id)
Índices: doc_venta_recarga_detalle_pkey (id) UNIQUE.

#### public.doc_venta_reporte (S1 fila 1180)
Columnas: id:bigint! D; id_doc_tipo:bigint!; id_rpt_encabezado:bigint!.
- FOREIGN KEY `fk_id_doc_tipo` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rpt_encabezado` (id_rpt_encabezado) → public.rpt_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_doc_venta_reporte` (id)
Índices: pk_id_doc_venta_reporte (id) UNIQUE.

#### public.doc_venta_tpv (S1 fila 1182)
Columnas: id:bigint! D; amount:numeric; txn_id:character varying; creationdate:timestamp without time zone; operationdate:timestamp without time zone; status:character varying; description:character varying; transactiontype:character varying; operationtype:character varying; method:character varying; errormessage:character varying; errorcode:character varying; card_id:character varying; card_type:character varying; card_brand:character varying; card_address:character varying; card_cardnumber:character varying; card_holdername:character varying; card_expirationyear:character varying; card_expirationmonth:character varying; card_bankname:character varying; card_bankcode:character varying; card_fromcurrency:character varying; card_tocurrency:character varying; card_date:character varying; card_value:character varying; card_rate:character varying; autorizacion:character varying; orderid:character varying; bankaccount:character varying; customerid:character varying; duedate:character varying; fee_amount:numeric; fee_tax:numeric; metadata:character varying; currency:character varying; refunds:character varying; gateway:character varying; refund:character varying; cardpoints:character varying; riskdata:character varying; paymentmethod_type:character varying; paymentmethod_reference:character varying; paymentmethod_barcodeurl:character varying; paymentmethod_barcodepaybinurl:character varying; paymentmethod_paybinreference:character varying; paymentmethod_agreement:character varying; paymentmethod_bank:character varying; paymentmethod_clabe:character varying; paymentmethod_name:character varying; paypal:json.
- PRIMARY KEY `doc_venta_tpv_pkey` (id)
Índices: doc_venta_tpv_pkey (id) UNIQUE.

#### public.doc_venta_variable (S1 fila 1184)
Columnas: id:bigint! D; descripcion:character varying; valor:character varying D; nombre:character varying; id_frm_campo_tipo:bigint!; tabla:character varying; columna:character varying; condicion:character varying; obligatorio:boolean D; observaciones:text; id_doc_tipo:bigint; orden:character varying.
- FOREIGN KEY `fk_id_doc_tipo` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_frm_campo_tipo` (id_frm_campo_tipo) → public.frm_campo_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_variable_pkey` (id)
Índices: doc_venta_variable_pkey (id) UNIQUE.

#### public.doc_venta_variable_detalle_opciones (S1 fila 1185)
Columnas: id:bigint! D; id_doc_venta_variable:bigint!; id_doc_venta_variable_opciones:bigint!.
- FOREIGN KEY `fk_id_doc_venta_variable` (id_doc_venta_variable) → public.doc_venta_variable (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_variable_opciones` (id_doc_venta_variable_opciones) → public.doc_venta_variable_opciones (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_variable_detalle_opciones_pkey` (id)
Índices: doc_venta_variable_detalle_opciones_pkey (id) UNIQUE.

#### public.doc_venta_variable_opciones (S1 fila 1188)
Columnas: id:bigint! D; descripcion:character varying; valor:numeric; fecha:date; orden:numeric.
- PRIMARY KEY `doc_venta_variable_opciones_pkey` (id)
Índices: doc_venta_variable_opciones_pkey (id) UNIQUE.

#### venta.cliente_contrato_emision (S1 fila 2796)
Columnas: id_cliente_contrato_cliente:bigint!; plantilla:bytea!; variables:jsonb!; archivo_word:bytea!; archivo_pdf:bytea!; fecha_registro:timestamp without time zone! D; usuario_registro:text!.
- FOREIGN KEY `cliente_contrato_emision_id_cliente_contrato_cliente_fkey` (id_cliente_contrato_cliente) → public.cliente_contrato_cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_contrato_emision_pkey` (id_cliente_contrato_cliente)
Índices: cliente_contrato_emision_pkey (id_cliente_contrato_cliente) UNIQUE.

#### venta.cliente_contrato_evidencia (S1 fila 2797)
Columnas: id:bigint! D; id_cliente_contrato_cliente:bigint!; archivo:bytea!; nombre:character varying(255)!; sha256:character varying(64); fecha_registro:timestamp without time zone! D; usuario_registro:text.
- FOREIGN KEY `cliente_contrato_evidencia_id_cliente_contrato_cliente_fkey` (id_cliente_contrato_cliente) → public.cliente_contrato_cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cliente_contrato_evidencia_pkey` (id)
Índices: cliente_contrato_evidencia_id_cliente_contrato_cliente_id_idx (id_cliente_contrato_cliente, id); cliente_contrato_evidencia_pkey (id) UNIQUE.

#### venta.doc_venta_contrato (S1 fila 2799)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint!; id_cliente_contrato:bigint!; plantilla:bytea!; variables:jsonb!; archivo_word:bytea!; archivo_pdf:bytea!; fecha_registro:timestamp without time zone! D; id_rh_empleado_registro:bigint.
- FOREIGN KEY `doc_venta_contrato_id_cliente_contrato_fkey` (id_cliente_contrato) → public.cliente_contrato (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_contrato_id_doc_venta_encabezado_fkey` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE CASCADE, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_contrato_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_contrato_pkey` (id)
- UNIQUE `uq_doc_venta_contrato_plantilla` (id_doc_venta_encabezado, id_cliente_contrato)
Índices: ix_doc_venta_contrato_documento (id_doc_venta_encabezado, fecha_registro); doc_venta_contrato_pkey (id) UNIQUE; uq_doc_venta_contrato_plantilla (id_doc_venta_encabezado, id_cliente_contrato) UNIQUE.

#### venta.doc_venta_equipo_mantenimiento (S1 fila 2801)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint!; id_tal_equipo:bigint!; orden:integer! D; servicio_1_horas:integer; servicio_1_fecha:date; servicio_2_horas:integer; servicio_2_fecha:date; servicio_3_horas:integer; servicio_3_fecha:date; servicio_4_horas:integer; servicio_4_fecha:date; fecha_registro:timestamp without time zone! D; id_rh_empleado_registro:bigint.
- CHECK `doc_venta_equipo_mantenimiento_orden_check` (orden); expresión no reproducida
- CHECK `doc_venta_equipo_mantenimiento_servicio_1_horas_check` (servicio_1_horas); expresión no reproducida
- CHECK `doc_venta_equipo_mantenimiento_servicio_2_horas_check` (servicio_2_horas); expresión no reproducida
- CHECK `doc_venta_equipo_mantenimiento_servicio_3_horas_check` (servicio_3_horas); expresión no reproducida
- CHECK `doc_venta_equipo_mantenimiento_servicio_4_horas_check` (servicio_4_horas); expresión no reproducida
- FOREIGN KEY `doc_venta_equipo_mantenimiento_id_doc_venta_encabezado_fkey` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE CASCADE, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_equipo_mantenimiento_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_equipo_mantenimiento_id_tal_equipo_fkey` (id_tal_equipo) → public.tal_equipo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_equipo_mantenimiento_pkey` (id)
- UNIQUE `uq_doc_venta_equipo_mantenimiento` (id_doc_venta_encabezado, id_tal_equipo)
Índices: ix_doc_venta_equipo_mantenimiento_documento (id_doc_venta_encabezado, orden); ix_doc_venta_equipo_mantenimiento_equipo (id_tal_equipo); doc_venta_equipo_mantenimiento_pkey (id) UNIQUE; uq_doc_venta_equipo_mantenimiento (id_doc_venta_encabezado, id_tal_equipo) UNIQUE.

#### venta.doc_venta_mantenimiento_pago (S1 fila 2803)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint!; fecha:date!; importe:numeric(18,2)!; orden:integer! D; estatus:character varying(20)! D; fecha_pago:date; importe_pagado:numeric(18,2)! D; fecha_registro:timestamp without time zone! D; id_rh_empleado_registro:bigint.
- CHECK `doc_venta_mantenimiento_pago_estatus_check` (estatus); expresión no reproducida
- CHECK `doc_venta_mantenimiento_pago_importe_check` (importe); expresión no reproducida
- CHECK `doc_venta_mantenimiento_pago_importe_pagado_check` (importe_pagado); expresión no reproducida
- CHECK `doc_venta_mantenimiento_pago_orden_check` (orden); expresión no reproducida
- FOREIGN KEY `doc_venta_mantenimiento_pago_id_doc_venta_encabezado_fkey` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE CASCADE, UPDATE NO ACTION
- FOREIGN KEY `doc_venta_mantenimiento_pago_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_venta_mantenimiento_pago_pkey` (id)
Índices: ix_doc_venta_mantenimiento_pago_documento (id_doc_venta_encabezado, fecha, orden); doc_venta_mantenimiento_pago_pkey (id) UNIQUE.

### 7.2 Complementarias (102)
#### public.cc_catalogo (S1 fila 100)
Columnas: id:bigint!; descripcion:character varying!; ubicacion:character varying; id_padre:bigint; final:boolean D; predeterminado:boolean D; id_con_catalogo:bigint; id_fin_estado_flujo:bigint; agrupador:character varying.
- FOREIGN KEY `fk_id_cc_catalogo` (id_padre) → public.cc_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo` (id_con_catalogo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_estado_flujo` (id_fin_estado_flujo) → public.fin_estado_flujo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `cc_catalogo_pkey` (id)
- UNIQUE `cc_catalogo_descripcion_key` (descripcion)
Índices: cc_catalogo_descripcion_key (descripcion) UNIQUE; cc_catalogo_pkey (id) UNIQUE.

#### public.cc_lista (S1 fila 101)
Columnas: id:bigint! D; descripcion:character varying; orden_compra:boolean D; cuenta:boolean.
- PRIMARY KEY `pk_id_cc_lista` (id)
Índices: pk_id_cc_lista (id) UNIQUE.

#### public.cc_lista_distribucion (S1 fila 102)
Columnas: id:bigint! D; id_cc_lista:bigint!; id_cc_catalogo:bigint!; porcentaje:numeric D.
- FOREIGN KEY `fk_id_cc_catalogo` (id_cc_catalogo) → public.cc_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cc_lista` (id_cc_lista) → public.cc_lista (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_cc_lista_distribucion` (id)
Índices: pk_id_cc_lista_distribucion (id) UNIQUE.

#### public.cfg_documento (S1 fila 113)
Columnas: id:bigint!; descripcion:character varying(255)!; cadena:character varying!; valor:bigint!; modulo:bigint D; observaciones:text D; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint.
- FOREIGN KEY `cfg_documento_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_cfg_documento` (id)
Índices: pk_id_cfg_documento (id) UNIQUE.

#### public.clb_membresia (S1 fila 157)
Columnas: id:bigint! D; nombre:character varying!; paterno:character varying; materno:character varying; calle:character varying; colonia:character varying; num_ext:character varying; num_int:character varying; id_clb_membresia_clasifica:bigint!; correo:character varying; tel_fax:character varying; tel_oficina:character varying; tel_movil:character varying; cp:character varying; rfc:character varying; id_clb_membresia_estatus:bigint! D; id_municipio:bigint; codigo:character varying; fecha_ingreso:date; imagen:bytea; fecha_nacimiento:date; id_cliente:bigint; fecha_vence:date D; twitter:character varying; clave:character varying; whatsapp:character varying; referenciabancaria:character varying; dispositivo_domicilio:character varying D; dispositivo_agua:character varying D; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint; observaciones:text D.
- FOREIGN KEY `clb_membresia_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_clb_membresia_clasifica` (id_clb_membresia_clasifica) → public.clb_membresia_clasifica (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_clb_membresia_estatus` (id_clb_membresia_estatus) → public.clb_membresia_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `clb_membresia_pkey` (id)
Índices: clb_membresia_pkey (id) UNIQUE.

#### public.clb_membresia_adeudo (S1 fila 158)
Columnas: id:bigint! D; id_clb_membresia:bigint!; importe:numeric D; fecha:date D; dias:integer D; id_inv_producto:bigint!; observaciones:character varying; id_doc_venta_detalle:bigint; id_clb_membresia_adeudo_estatus:bigint D; abril:character varying; golf:character varying; fecha_final:date; id_clb_lectura_info:bigint; id_doc_estatus:bigint D.
- FOREIGN KEY `clb_membresia_adeudo_id_doc_estatus_fkey` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_clb_lectura_info` (id_clb_lectura_info) → public.clb_lectura_info (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_clb_membresia` (id_clb_membresia) → public.clb_membresia (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `clb_membresia_adeudo_pkey` (id)
Índices: clb_membresia_adeudo_pkey (id) UNIQUE.

#### public.colonia (S1 fila 341)
Columnas: id:bigint! D; descripcion:character varying; c_colonia:character varying; codigopostal:character varying.
- PRIMARY KEY `colonia_pkey` (id)
Índices: colonia_pkey (id) UNIQUE.

#### public.con_accion (S1 fila 343)
Columnas: id:bigint!; descripcion:character varying(100)!; id_con_poliza_tipo:bigint!; id_doc_impuesto_iva:bigint; id_doc_impuesto_iva_retencion:bigint; id_doc_impuesto_isr_retencion:bigint; id_con_accion_provision:bigint; id_conf_empresa:bigint D.
- FOREIGN KEY `fk_id_con_accion` (id_con_accion_provision) → public.con_accion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_poliza_tipo` (id_con_poliza_tipo) → public.con_poliza_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_conf_empresa` (id_conf_empresa) → public.conf_empresa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_impuesto_isr_retencion` (id_doc_impuesto_isr_retencion) → public.doc_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_impuesto_iva` (id_doc_impuesto_iva) → public.doc_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_impuesto_iva_retencion` (id_doc_impuesto_iva_retencion) → public.doc_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `id_con_accion` (id)
- UNIQUE `uq_descripcion_con_accion` (descripcion)
Índices: id_con_accion (id) UNIQUE; uq_descripcion_con_accion (descripcion) UNIQUE.

#### public.con_accion_detalle (S1 fila 344)
Columnas: id:bigint!; id_con_catalogo:bigint!; cargo:numeric(15,5)! D; abono:numeric(15,5)! D; id_con_accion:bigint!; variable:character varying!; id_con_catalogo_saldo:bigint; funcion:text; id_doc_estatus:bigint; id_cc_catalogo_accion:bigint; id_cc_catalogo:bigint.
- FOREIGN KEY `fk_id_cc_catalogo` (id_cc_catalogo) → public.cc_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cc_catalogo_accion` (id_cc_catalogo_accion) → public.cc_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_accion` (id_con_accion) → public.con_accion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo` (id_con_catalogo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_saldo` (id_con_catalogo_saldo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `con_accion_detalle_pkey` (id)
Índices: con_accion_detalle_pkey (id) UNIQUE.

#### public.con_catalogo (S1 fila 421)
Columnas: descripcion:character varying!; id_catalogo_tipo:integer!; clasificacion:integer!; id_padre:integer; cuenta:character varying(50)!; id:bigint! D; financiera:boolean; id_clasificacion:bigint; id_con_catalogo_complementaria:bigint; id_con_catalogo_sat:bigint; id_fin_moneda:bigint D; id_con_catalogo_extra:bigint; final:boolean D; id_con_catalogo_tipo_gasto:bigint; id_con_catalogo_agrupa:bigint; id_conf_empresa:bigint; activa:boolean D; entrada:boolean D; id_con_catalogo_creditodeuda:bigint; id_con_catalogo_fiscal:bigint; id_con_catalogo_nif:bigint; descripcion_alterna:character varying; id_fis_catalogo:bigint; id_fis_informativo:bigint; colectiva:boolean D; presupuestal:boolean D; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint.
- FOREIGN KEY `con_catalogo_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_agrupa` (id_con_catalogo_agrupa) → public.con_catalogo_agrupa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_complementaria` (id_con_catalogo_complementaria) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_creditodeuda` (id_con_catalogo_creditodeuda) → public.con_catalogo_creditodeuda (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_extra` (id_con_catalogo_extra) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_fiscal` (id_con_catalogo_fiscal) → public.con_catalogo_fiscal (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_nif` (id_con_catalogo_nif) → public.con_catalogo_nif (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_sat` (id_con_catalogo_sat) → public.con_catalogo_sat (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_tipo_gasto` (id_con_catalogo_tipo_gasto) → public.con_catalogo_tipo_gasto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_conf_empresa` (id_conf_empresa) → public.conf_empresa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_moneda` (id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fis_catalogo` (id_fis_catalogo) → public.fis_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fis_informativo` (id_fis_informativo) → public.fis_informativo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_con_catalogo` (id)
- UNIQUE `pk_cuenta_catalogo` (cuenta)
Índices: pk_cuenta_catalogo (cuenta) UNIQUE; pk_id_con_catalogo (id) UNIQUE.

#### public.con_catalogo_inv_catalogo (S1 fila 446)
Columnas: id:bigint! D; id_inv_catalogo:bigint!; id_con_catalogo_relacion:bigint!; id_con_catalogo:bigint; id_cc_lista:bigint.
- FOREIGN KEY `con_catalogo_inv_catalogo_id_cc_lista_fkey` (id_cc_lista) → public.cc_lista (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `con_catalogo_inv_catalogo_id_con_catalogo_fkey` (id_con_catalogo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `con_catalogo_inv_catalogo_id_con_catalogo_relacion_fkey` (id_con_catalogo_relacion) → public.con_catalogo_relacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `con_catalogo_inv_catalogo_id_inv_catalogo_fkey` (id_inv_catalogo) → public.inv_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `con_catalogo_inv_catalogo_pkey` (id)
Índices: con_catalogo_inv_catalogo_pkey (id) UNIQUE.

#### public.con_catalogo_inv_producto (S1 fila 448)
Columnas: id:bigint! D; id_inv_producto:bigint!; id_con_catalogo_relacion:bigint!; id_con_catalogo:bigint; id_cc_lista:bigint; id_rh_departamento:bigint.
- FOREIGN KEY `con_catalogo_inv_producto_id_cc_lista_fkey` (id_cc_lista) → public.cc_lista (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `con_catalogo_inv_producto_id_con_catalogo_fkey` (id_con_catalogo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `con_catalogo_inv_producto_id_con_catalogo_relacion_fkey` (id_con_catalogo_relacion) → public.con_catalogo_relacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `con_catalogo_inv_producto_id_inv_producto_fkey` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `con_catalogo_inv_producto_id_rh_departamento_fkey` (id_rh_departamento) → public.rh_departamento (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `con_catalogo_inv_producto_id_rh_departamento_fkey1` (id_rh_departamento) → public.rh_departamento (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `con_catalogo_inv_producto_id_rh_departamento_fkey2` (id_rh_departamento) → public.rh_departamento (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `con_catalogo_inv_producto_pkey` (id)
Índices: con_catalogo_inv_producto_pkey (id) UNIQUE.

#### public.con_gasto_estatus (S1 fila 504)
Columnas: id:bigint! D; id_con_gasto_encabezado:bigint!; id_doc_estatus:bigint! D; id_rh_empleado:bigint!; fecha:timestamp without time zone! D; descripcion:character varying; referencia:character varying; id_doc_estatus_causa:bigint; id_con_poliza_encabezado:bigint.
- FOREIGN KEY `fk_id_con_gasto_encabezado` (id_con_gasto_encabezado) → public.con_gasto_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_poliza_encabezado` (id_con_poliza_encabezado) → public.con_poliza_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus_causa` (id_doc_estatus_causa) → public.doc_estatus_causa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `con_gasto_estatus_pkey` (id)
Índices: con_gasto_estatus_pkey (id) UNIQUE.

#### public.con_periodo (S1 fila 518)
Columnas: id:bigint!; id_con_periodo_estatus:bigint!; ejercicio:integer!; descripcion:character varying!.
- FOREIGN KEY `fk_id_con_periodo_estatus` (id_con_periodo_estatus) → public.con_periodo_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_con_periodo` (id)
- UNIQUE `uk_ejercicio` (ejercicio)
Índices: pk_id_con_periodo (id) UNIQUE; uk_ejercicio (ejercicio) UNIQUE.

#### public.con_periodo_cierre (S1 fila 521)
Columnas: id:bigint! D; id_con_periodo:bigint; id_periodo:bigint; id_con_periodo_estatus:bigint; coeficiente:numeric D; factor_no_deducible:numeric D.
- FOREIGN KEY `fk_id_con_periodo` (id_con_periodo) → public.con_periodo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_periodo_estatus` (id_con_periodo_estatus) → public.con_periodo_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_periodo` (id_periodo) → public.periodo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `con_periodo_cierre_pkey` (id)
Índices: con_periodo_cierre_pkey (id) UNIQUE.

#### public.con_poliza_consecutivo (S1 fila 528)
Columnas: ejercicio:integer!; id_con_poliza_tipo:bigint!; folio:bigint!; id:bigint! D; id_periodo:integer.
- FOREIGN KEY `fk_id_con_poliza_tipo` (id_con_poliza_tipo) → public.con_poliza_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_periodo` (id_periodo) → public.periodo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `con_poliza_consecutivo_pkey` (id)
Índices: con_poliza_consecutivo_pkey (id) UNIQUE.

#### public.con_poliza_detalle (S1 fila 530)
Columnas: id:bigint! D; id_con_poliza_encabezado:bigint!; id_con_catalogo:bigint!; descripcion:text; cargo:numeric(15,2); abono:numeric(15,2); referencia:text; id_cc_catalogo:bigint; id_doc_venta_encabezado:bigint; tc:numeric D; cargo_me:numeric D; abono_me:numeric D; id_proveedor:bigint; id_cliente:bigint; id_fin_concepto:bigint; id_rh_empleado:bigint; id_fin_banco:bigint; id_doc_estatus:bigint; id_doc_compra_detalle_impuesto:bigint; id_doc_venta_detalle_impuesto:bigint; id_con_gasto_detalle_impuesto:bigint; id_fin_movimiento_compra_referencia_impuesto:bigint; id_fin_movimiento_venta_referencia_impuesto:bigint; id_fin_movimiento_gasto_referencia_impuesto:bigint; id_crm_proyecto:bigint; id_inv_producto:bigint; saldo:numeric D; id_fin_agrupador:bigint.
- FOREIGN KEY `fk_id_cc_catalogo` (id_cc_catalogo) → public.cc_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_gasto_detalle_impuesto` (id_con_gasto_detalle_impuesto) → public.con_gasto_detalle_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_poliza_encabezado` (id_con_poliza_encabezado) → public.con_poliza_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_proyecto` (id_crm_proyecto) → public.crm_proyecto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_compra_detalle_impuesto` (id_doc_compra_detalle_impuesto) → public.doc_compra_detalle_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle_impuesto` (id_doc_venta_detalle_impuesto) → public.doc_venta_detalle_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_agrupador` (id_fin_agrupador) → public.fin_agrupador (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_banco` (id_fin_banco) → public.fin_banco (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_concepto` (id_fin_concepto) → public.fin_concepto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_movimiento_compra_referencia_impuesto` (id_fin_movimiento_compra_referencia_impuesto) → public.fin_movimiento_compra_referencia_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_movimiento_gasto_referencia_impuesto` (id_fin_movimiento_gasto_referencia_impuesto) → public.fin_movimiento_gasto_referencia_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_movimiento_venta_referencia_impuesto` (id_fin_movimiento_venta_referencia_impuesto) → public.fin_movimiento_venta_referencia_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_proveedor` (id_proveedor) → public.proveedor (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_con_poliza_detalle` (id)
Índices: idx_id_con_poliza_encabezado (id_con_poliza_encabezado); pk_id_con_poliza_detalle (id) UNIQUE.

#### public.con_poliza_encabezado (S1 fila 536)
Columnas: id:integer!; numero:integer; descripcion:text; fecha:date; id_con_poliza_tipo:integer; id_con_poliza_estatus:bigint; id_cc_catalogo:bigint; id_conf_empresa:bigint D; id_poliza_encabezado:bigint; observaciones:character varying; tc_general:numeric D; id_fin_moneda:bigint D; id_periodo:bigint!; id_doc_venta_encabezado:bigint; id_doc_compra_encabezado:bigint; id_con_gasto_encabezado:bigint; id_fin_movimiento_encabezado:bigint; id_doc_estatus:bigint; fecha_registro:timestamp without time zone D; id_rh_empleado:bigint; id_con_poliza_cancela:bigint; id_nom_nomina:bigint; afectacion:date.
- FOREIGN KEY `con_poliza_encabezado_fk` (id_cc_catalogo) → public.cc_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_gasto_encabezado` (id_con_gasto_encabezado) → public.con_gasto_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_poliza_cancela` (id_con_poliza_cancela) → public.con_poliza_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_poliza_estatus` (id_con_poliza_estatus) → public.con_poliza_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_poliza_tipo` (id_con_poliza_tipo) → public.con_poliza_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_conf_empresa` (id_conf_empresa) → public.conf_empresa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_compra_encabezado` (id_doc_compra_encabezado) → public.doc_compra_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_moneda` (id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_movimiento_encabezado` (id_fin_movimiento_encabezado) → public.fin_movimiento_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_nom_nomina` (id_nom_nomina) → public.nom_nomina (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_periodo` (id_periodo) → public.periodo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_poliza_encabezado` (id_poliza_encabezado) → public.con_poliza_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_con_poliza_encabezado` (id)
Índices: pk_id_con_poliza_encabezado (id) UNIQUE.

#### public.con_poliza_tipo (S1 fila 542)
Columnas: id:bigint!; descripcion:character varying(20).
- PRIMARY KEY `pk_con_poliza_tipo` (id)
Índices: pk_con_poliza_tipo (id) UNIQUE.

#### public.con_saldo (S1 fila 554)
Columnas: id_con_catalogo:bigint!; id_periodo:bigint!; saldo_inicial:numeric(15,2)!; cargo:numeric(15,2)!; abono:numeric(15,2)!; id_cc_catalogo:bigint; id_con_periodo:bigint; id_conf_empresa:bigint D; saldo_inicial_me:numeric(15,2) D; cargo_me:numeric(15,2) D; abono_me:numeric(15,2) D; saldo_inicial_con:numeric D; cargo_con:numeric D; abono_con:numeric D.
- FOREIGN KEY `fk_id_cc_catalogo` (id_cc_catalogo) → public.cc_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo` (id_con_catalogo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_periodo` (id_con_periodo) → public.con_periodo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_conf_empresa` (id_conf_empresa) → public.conf_empresa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_periodo` (id_periodo) → public.periodo (id); DELETE NO ACTION, UPDATE NO ACTION
Índices: idx_id_con_catalogo (id_con_catalogo).

#### public.conf_empresa (S1 fila 560)
Columnas: nombre:character varying; calle:character varying; num_ext:character varying; num_int:character varying; colonia:character varying; estado:character varying; codigo:character varying; pais:character varying; id:bigint! D; rfc:character varying(13); contador:character varying; administrador:character varying; localidad:character varying; municipio:character varying; regimen:character varying; cedula:character varying; director:character varying; representante:character varying; observaciones:character varying; nombrecomercial:character varying; autoriza:character varying; numero:character varying D; registro_patronal:character varying; estatus:integer D; id_conf_empresa_estatus:bigint D; id_rh_puesto_riesgo:bigint; curp:character varying; id_sat_regimenfiscal:bigint; identificador:character varying; id_conf_empresa_union:bigint; id_municipio:bigint; representante_rfc:character varying(13); representante_curp:character varying(18); id_pais:bigint; prueba:boolean D; aviso_privacidad:text; id_conf_origen_recursos:bigint! D; fonacot:character varying D; ss:character varying D; camara:character varying D; comision:character varying D; id_colonia:bigint; fiel_pfx:bytea; fiel_pass:character varying; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint; fiel_cer:bytea; fiel_key:bytea.
- FOREIGN KEY `conf_empresa_id_colonia_fkey` (id_colonia) → public.colonia (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `conf_empresa_id_conf_origen_recursos_fkey` (id_conf_origen_recursos) → public.conf_origen_recursos (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `conf_empresa_id_pais_fkey` (id_pais) → public.pais (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `conf_empresa_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_conf_empresa_estatus` (id_conf_empresa_estatus) → public.conf_empresa_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_conf_empresa_union` (id_conf_empresa_union) → public.conf_empresa_union (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_municipio` (id_municipio) → public.municipio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_puesto_riesgo` (id_rh_puesto_riesgo) → public.rh_puesto_riesgo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_regimenfiscal` (id_sat_regimenfiscal) → public.sat_regimenfiscal (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_conf_empresa` (id)
Índices: pk_id_conf_empresa (id) UNIQUE.

#### public.conf_empresa_imagen (S1 fila 564)
Columnas: id:bigint! D; descripcion:character varying; imagen:bytea; nombre_archivo:character varying; id_conf_empresa:bigint; tumbnail:bytea.
- FOREIGN KEY `fk_id_conf_empresa` (id_conf_empresa) → public.conf_empresa (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `conf_empresa_imagen_pkey` (id)
- UNIQUE `conf_empresa_imagen_descripcion_uk` (descripcion)
Índices: conf_empresa_imagen_descripcion_uk (descripcion) UNIQUE; conf_empresa_imagen_pkey (id) UNIQUE.

#### public.consecutivos (S1 fila 579)
Columnas: id:bigint!; descripcion:character varying(255)!; consecutivo:bigint!; origen1:character varying; origen2:character varying; origen3:character varying.
- PRIMARY KEY `consecutivos_pkey` (id)
- UNIQUE `u_id` (descripcion, id)
Índices: consecutivos_pkey (id) UNIQUE; u_id (descripcion, id) UNIQUE.

#### public.crm_proyecto (S1 fila 792)
Columnas: id:bigint! D; descripcion:character varying; id_crm_proyecto_tipo:bigint! D; id_crm_actividad_estatus:bigint; id_rh_empleado:bigint! D; id_crm_prioridad:bigint! D; fecha_inicial:date D; fecha_final:date D; texto:text; id_cliente:bigint; id_cliente_potencial:bigint; id_cc_catalogo:bigint; lunes:numeric D; martes:numeric D; miercoles:numeric D; jueves:numeric D; viernes:numeric D; sabado:numeric D; domingo:numeric D; ubicacion:text; codigo:character varying D; id_con_catalogo:bigint; folio:bigint; id_doc_estatus:bigint D; id_doc_tipo:bigint; id_conf_registro_patronal:bigint.
- FOREIGN KEY `crm_proyecto_id_conf_registro_patronal_fkey` (id_conf_registro_patronal) → public.conf_registro_patronal (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `crm_proyecto_id_doc_tipo_fkey` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cc_catalogo` (id_cc_catalogo) → public.cc_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_potencial` (id_cliente_potencial) → public.cliente_potencial (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo` (id_con_catalogo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_actividad_estatus` (id_crm_actividad_estatus) → public.crm_actividad_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_prioridad` (id_crm_prioridad) → public.crm_prioridad (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_proyecto_tipo` (id_crm_proyecto_tipo) → public.crm_proyecto_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_crm_proyecto` (id)
Índices: pk_id_crm_proyecto (id) UNIQUE.

#### public.doc_caja (S1 fila 871)
Columnas: id:bigint! D; descripcion:character varying; id_doc_tipo:bigint!; id_cliente:bigint!; id_doc_tipo_boleta:bigint; id_doc_tipo_factura:bigint; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint.
- FOREIGN KEY `doc_caja_id_doc_tipo_boleta_fkey` (id_doc_tipo_boleta) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_caja_id_doc_tipo_factura_fkey` (id_doc_tipo_factura) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_caja_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_doc_caja` (id)
Índices: pk_id_doc_caja (id) UNIQUE.

#### public.doc_caja_empleado (S1 fila 872)
Columnas: id:bigint! D; id_doc_caja:bigint!; id_rh_empleado:bigint!.
- FOREIGN KEY `fk_id_doc_caja` (id_doc_caja) → public.doc_caja (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_doc_caja_empleado` (id)
- UNIQUE `uk_doc_caja_empleado` (id_doc_caja, id_rh_empleado)
Índices: pk_id_doc_caja_empleado (id) UNIQUE; uk_doc_caja_empleado (id_doc_caja, id_rh_empleado) UNIQUE.

#### public.doc_cobro (S1 fila 875)
Columnas: id:bigint!; descripcion:character varying(50)!; id_con_catalogo:bigint; id_fin_banco:bigint; descripcion_sat:character varying; comision:numeric D; banco:integer D; id_inv_producto:bigint; adeudo:boolean D; anticipo:boolean D; id_doc_cobro_sat:bigint; codigo:character varying; predeterminado:boolean D; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint.
- FOREIGN KEY `doc_cobro_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo` (id_con_catalogo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_cobro_sat` (id_doc_cobro_sat) → public.doc_cobro_sat (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_banco` (id_fin_banco) → public.fin_banco (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_doc_cobro` (id)
- UNIQUE `uq_descripcion_doc_cobro` (descripcion)
Índices: pk_id_doc_cobro (id) UNIQUE; uq_descripcion_doc_cobro (descripcion) UNIQUE.

#### public.doc_compra_auxiliar (S1 fila 884)
Columnas: id:bigint! D; id_doc_compra_detalle:bigint!; id_inv_stock_auxiliar:bigint!; cantidad:numeric!.
- FOREIGN KEY `doc_compra_auxiliar_id_doc_compra_detalle_fkey` (id_doc_compra_detalle) → public.doc_compra_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_compra_auxiliar_id_inv_stock_auxiliar_fkey` (id_inv_stock_auxiliar) → public.inv_stock_auxiliar (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_compra_auxiliar_pkey` (id)
Índices: doc_compra_auxiliar_pkey (id) UNIQUE.

#### public.doc_compra_detalle (S1 fila 893)
Columnas: id_doc_compra_encabezado:bigint!; id_inv_producto:bigint!; cantidad:numeric(15,5)!; descuento:numeric(15,5)! D; precio:numeric(15,5)!; id:bigint!; importe:numeric(15,2); codigo:character varying; fecha:date D; observaciones:character varying; descripcion:character varying; hora:timestamp without time zone D; saldo:numeric D; recepcion:boolean D; recepcion_fecha:timestamp without time zone; descuento_general:numeric D; id_inv_ubicacion_entra:bigint D; id_inv_ubicacion_sale:bigint D; id_rh_empleado_consumo:bigint; id_doc_compra_detalle:bigint; id_fin_moneda:bigint; tc:numeric D; costo_ml:numeric D; costo_me:numeric D; conteo1:numeric; conteo2:numeric; existencia:numeric; aceptado:boolean D; costo_tipo:integer D; id_rh_puesto:bigint; id_con_activo:bigint; id_doc_venta_detalle:bigint; gasto_ml:numeric D; gasto_me:numeric D; archivo:bytea; id_inv_almacen:bigint; afecta_inventario:boolean D; id_doc_compra_detalle_clasifica:bigint; id_inv_producto_division:bigint; fecha_entrega:date; id_crm_proyecto:bigint; id_doc_estatus:bigint; bloqueado:boolean! D; id_doc_compra_version:bigint; id_crm_proyecto_tarea:bigint; id_producto_unidad_equivale_detalle:bigint; cantidad_inicial:numeric D; cantidad_disponible:numeric D; cantidad_entregada:numeric D; despachado:boolean D.
- FOREIGN KEY `doc_compra_detalle_id_crm_proyecto_tarea_fkey` (id_crm_proyecto_tarea) → public.crm_proyecto_tarea (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_compra_detalle_id_doc_compra_version_fkey` (id_doc_compra_version) → public.doc_compra_version (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_compra_detalle_id_producto_unidad_equivale_detalle_fkey` (id_producto_unidad_equivale_detalle) → public.producto_unidad_equivale_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_activo` (id_con_activo) → public.con_activo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_proyecto` (id_crm_proyecto) → public.crm_proyecto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_compra_detalle` (id_doc_compra_detalle) → public.doc_compra_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_compra_detalle_clasifica` (id_doc_compra_detalle_clasifica) → public.doc_compra_detalle_clasifica (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_moneda` (id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_almacen` (id_inv_almacen) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto_division` (id_inv_producto_division) → public.inv_producto_division (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_ubicacion_entra` (id_inv_ubicacion_entra) → public.inv_ubicacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_ubicacion_sale` (id_inv_ubicacion_sale) → public.inv_ubicacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado_consumo` (id_rh_empleado_consumo) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_puesto` (id_rh_puesto) → public.rh_puesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `id_doc_compra_encabezado` (id_doc_compra_encabezado) → public.doc_compra_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_compra_detalle_pkey` (id)
Índices: idx_id_doc_compra_encabezado (id_doc_compra_encabezado); doc_compra_detalle_pkey (id) UNIQUE.

#### public.doc_compra_detalle_impuesto (S1 fila 916)
Columnas: id_doc_impuesto:bigint!; id_doc_compra_detalle:bigint!; importe:numeric(15,2)!; id:bigint! D; descuento_general:numeric D.
- FOREIGN KEY `id_doc_compra_detalle` (id_doc_compra_detalle) → public.doc_compra_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `id_doc_impuesto` (id_doc_impuesto) → public.doc_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_compra_detalle_impuesto_pkey` (id)
Índices: idx_id_doc_compra_detalle (id_doc_compra_detalle); doc_compra_detalle_impuesto_pkey (id) UNIQUE.

#### public.doc_compra_detalle_propiedad (S1 fila 919)
Columnas: id:bigint! D; id_inv_propiedad:bigint; id_doc_compra_detalle:bigint!; valor:numeric; serie:character varying; texto:text; fecha:date; cantidad:numeric; pedimento:character varying; lote:character varying; fecha_fabricacion:date; fecha_caducidad:date; fecha_pedimento:date; gobierno:boolean D; id_inv_ubicacion:bigint D.
- FOREIGN KEY `doc_compra_detalle_propiedad_id_inv_ubicacion_fkey` (id_inv_ubicacion) → public.inv_ubicacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_compra_detalle` (id_doc_compra_detalle) → public.doc_compra_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_propiedad` (id_inv_propiedad) → public.inv_propiedad (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_compra_detalle_propiedad_pkey` (id)
Índices: idx_doc_compra_detalle_propiedad_detalle (id_doc_compra_detalle, id); doc_compra_detalle_propiedad_pkey (id) UNIQUE.

#### public.doc_compra_encabezado (S1 fila 931)
Columnas: id:bigint! D; id_proveedor:bigint!; id_doc_tipo:bigint!; fecha:timestamp without time zone! D; dias:integer! D; observaciones:character varying D; domicilio:character varying(255) D; referencia:character varying(255) D; folio:bigint; id_doc_tipo_referencia:bigint; folio_referencia:bigint; id_doc_estatus:bigint! D; id_inv_almacen:bigint; id_rh_empleado:bigint!; hora_inicio:time without time zone; hora_fin:time without time zone; id_con_poliza_encabezado:bigint; id_doc_gasto_encabezado:bigint; imagen:bytea; descuento:numeric D; id_prd_lineas:bigint; id_doc_venta_encabezado:bigint; id_fin_moneda:bigint D; uuid:character varying; id_cc_lista:bigint; fecha_entrega:date D; id_doc_estatus2:bigint; fecha_pago:date; tc_general:numeric D; id_doc_tipo_clasifica:bigint D; id_crm_proyecto:bigint; uuid_total:numeric D; id_doc_compra_referencia:bigint; id_con_presupuesto:bigint; id_sat_usocfdi:bigint; id_doc_cobro_sat:bigint; id_doc_venta_metodopago:bigint; id_doc_venta_pedido:bigint; cantidad:numeric D; utilidad:numeric D; fecha_inicia:date; fecha_termina:date; id_inv_producto:bigint; afecta_stock:boolean D; id_conf_sucursal:bigint D; id_rh_departamento:bigint; uuid_total_combustible:numeric D; id_mtto_orden:bigint; id_rh_empleado_comprobacion:bigint; id_tnq_encabezado:bigint; id_con_activo:bigint; id_proveedor_domicilio:bigint; id_rh_empleado_solicitud:bigint; id_doc_compra_clasificador:bigint; id_doc_venta_detalle:bigint; f_xml:bytea; f_pdf:bytea; p_xml:bytea; p_pdf:bytea; afectacion:date D; recepcion_observacion:text D; recepcion_folio:character varying D; recepcion_fecha:date; domicilio_entrega:text D; id_doc_compra_encabezado_devolucion:bigint; id_proveedor_contacto:bigint; id_inv_almacen_origen:bigint; id_inv_almacen_destino:bigint.
- CHECK `chk_tc_general` (tc_general); expresión no reproducida
- FOREIGN KEY `doc_compra_encabezado_id_con_activo_fkey` (id_con_activo) → public.con_activo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_compra_encabezado_id_doc_compra_clasificador_fkey` (id_doc_compra_clasificador) → public.doc_compra_clasificador (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_compra_encabezado_id_doc_compra_encabezado_devolucion_fkey` (id_doc_compra_encabezado_devolucion) → public.doc_compra_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_compra_encabezado_id_doc_venta_detalle_fkey` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_compra_encabezado_id_inv_almacen_destino_fkey` (id_inv_almacen_destino) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_compra_encabezado_id_inv_almacen_origen_fkey` (id_inv_almacen_origen) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_compra_encabezado_id_proveedor_contacto_fkey` (id_proveedor_contacto) → public.proveedor_contacto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_compra_encabezado_id_proveedor_domicilio_fkey` (id_proveedor_domicilio) → public.proveedor_domicilio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_compra_encabezado_id_rh_empleado_comprobacion_fkey` (id_rh_empleado_comprobacion) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_compra_encabezado_id_rh_empleado_solicitud_fkey` (id_rh_empleado_solicitud) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_compra_encabezado_id_tnq_encabezado_fkey` (id_tnq_encabezado) → public.tnq_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cc_lista` (id_cc_lista) → public.cc_lista (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_poliza_encabezado` (id_con_poliza_encabezado) → public.con_poliza_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_conf_sucursal` (id_conf_sucursal) → public.conf_sucursal (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_proyecto` (id_crm_proyecto) → public.crm_proyecto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_cobro_sat` (id_doc_cobro_sat) → public.doc_cobro_sat (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_compra_referencia` (id_doc_compra_referencia) → public.doc_compra_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus2` (id_doc_estatus2) → public.doc_estatus2 (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_gasto_encabezado` (id_doc_gasto_encabezado) → public.doc_gasto_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo_clasifica` (id_doc_tipo_clasifica) → public.doc_tipo_clasifica (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_metodopago` (id_doc_venta_metodopago) → public.doc_venta_metodopago (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_pedido` (id_doc_venta_pedido) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_moneda` (id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_almacen` (id_inv_almacen) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_mtto_orden` (id_mtto_orden) → public.mtto_orden (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_prd_lineas` (id_prd_lineas) → public.prd_lineas (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_proveedor` (id_proveedor) → public.proveedor (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_departamento` (id_rh_departamento) → public.rh_departamento (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_usocfdi` (id_sat_usocfdi) → public.sat_usocfdi (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_compra_encabezado_pkey` (id)
Índices: doc_compra_encabezado_pkey (id) UNIQUE.

#### public.doc_compra_estatus (S1 fila 947)
Columnas: id_doc_compra_encabezado:bigint!; id_doc_estatus:bigint! D; id_rh_empleado:bigint!; fecha:timestamp without time zone! D; descripcion:character varying; referencia:character varying; id:bigint! D; id_doc_estatus_causa:bigint; id_con_poliza_encabezado:bigint; id_fin_movimiento_compra_referencia:bigint.
- FOREIGN KEY `fk_id_con_poliza_encabezado` (id_con_poliza_encabezado) → public.con_poliza_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_compra_encabezado` (id_doc_compra_encabezado) → public.doc_compra_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus_causa` (id_doc_estatus_causa) → public.doc_estatus_causa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_movimiento_compra_referencia` (id_fin_movimiento_compra_referencia) → public.fin_movimiento_compra_referencia (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_compra_estatus_pkey` (id)
Índices: idx_doc_compra_estatus_id_doc_compra_encabezado (id_doc_compra_encabezado); doc_compra_estatus_pkey (id) UNIQUE.

#### public.doc_compra_variable (S1 fila 960)
Columnas: id:bigint! D; id_frm_campo_tipo:bigint!; id_doc_tipo:bigint; descripcion:character varying; valor:character varying D; nombre:character varying; tabla:character varying; columna:character varying; condicion:character varying; obligatorio:boolean D; observaciones:text; orden:character varying.
- FOREIGN KEY `fk_id_doc_tipo` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_frm_campo_tipo` (id_frm_campo_tipo) → public.frm_campo_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_compra_variable_pkey` (id)
Índices: doc_compra_variable_pkey (id) UNIQUE.

#### public.doc_corte (S1 fila 970)
Columnas: id_doc_cobro:bigint!; fecha:date!; id_doc_encabezado:bigint!; importe:numeric(15,2)!; recibido:numeric(15,2)!; id:bigint! D; numtarjeta:character varying; id_fin_movimiento_encabezado:bigint; id_fin_banco_catalogo:bigint; autorizacion:character varying; id_doc_corte_anticipo:bigint; id_doc_corte_adeudo:bigint; id_doc_estatus:bigint; id_fin_estado_cuenta:bigint; id_doc_corte_caja2:bigint; fecha_registro:timestamp with time zone D.
- FOREIGN KEY `fk_id_doc_corte_adeudo` (id_doc_corte_adeudo) → public.doc_corte_adeudo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_corte_anticipo` (id_doc_corte_anticipo) → public.doc_corte_anticipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_corte_caja2` (id_doc_corte_caja2) → public.doc_corte_caja (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_banco_catalogo` (id_fin_banco_catalogo) → public.fin_banco_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_estado_cuenta` (id_fin_estado_cuenta) → public.fin_estado_cuenta (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `pk_id_doc_cobro` (id_doc_cobro) → public.doc_cobro (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `pk_id_fin_movimiento_encabezado` (id_fin_movimiento_encabezado) → public.fin_movimiento_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_doc_corte` (id)
Índices: pk_id_doc_corte (id) UNIQUE.

#### public.doc_corte_caja (S1 fila 975)
Columnas: id:bigint! D; id_doc_caja:bigint!; id_rh_empleado:bigint!; id_doc_estatus:bigint D; fecha_inicial:timestamp without time zone!; fecha_final:timestamp without time zone; id_con_poliza_encabezado:bigint.
- FOREIGN KEY `fk_id_con_poliza_encabezado` (id_con_poliza_encabezado) → public.con_poliza_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_caja` (id_doc_caja) → public.doc_caja (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_doc_corte_caja` (id)
Índices: pk_id_doc_corte_caja (id) UNIQUE.

#### public.doc_estatus (S1 fila 988)
Columnas: id:bigint!; descripcion:character varying(25)!; observacion:character varying; incrementa:boolean! D; solicita:boolean D; id_anterior:bigint; orden:integer D; funcion:text; edicion:boolean D; mantenimiento:boolean D; formulario:boolean D; icono:character varying; color:character varying D; sys_autoriza:boolean D.
- FOREIGN KEY `fk_id_anterior` (id_anterior) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_estatus_pkey` (id)
Índices: doc_estatus_pkey (id) UNIQUE.

#### public.doc_estatus_tipo (S1 fila 993)
Columnas: id:bigint! D; id_doc_estatus:bigint; id_doc_tipo:bigint; id_anterior:bigint; manual:boolean D; color:character varying; funcion:text; afectacion:boolean D; edicion:boolean D; comentario:boolean D; repetir:boolean D; venta:boolean D; cierre:boolean D; archivo:boolean D; uuid:boolean D; autoriza:boolean D; id_con_accion:bigint; importable:boolean D; prorrateo:boolean D; id_doc_estatus_origen:bigint; ajusta_precio:boolean! D; ajusta_costo:boolean D; cobrable:boolean D; envia_correo:boolean D; id_inv_almacen_entra:bigint; id_inv_almacen_sale:bigint; aumenta:boolean! D; disminuye:boolean! D; ajusta:boolean! D; traspaso:boolean! D; factor_conversion_entra:boolean! D; factor_conversion_sale:boolean! D; transforma:boolean! D; estatus_detalle:boolean! D; bloqueo_detalle:boolean! D; pedido:boolean D; produccion:boolean D; preparado:boolean D; consignacion:boolean D; backorder:boolean D; final:boolean D; bloqueo:boolean D; validacion:boolean D; programa_pago:boolean D; recepcion_mp:boolean D; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint; imagen:boolean D; firma:boolean D; huella:boolean D; receptor:boolean D.
- FOREIGN KEY `doc_estatus_tipo_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_anterior` (id_anterior) → public.doc_estatus_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_accion` (id_con_accion) → public.con_accion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus_origen` (id_doc_estatus_origen) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_almacen_entra` (id_inv_almacen_entra) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_almacen_sale` (id_inv_almacen_sale) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_estatus_tipo_pkey` (id)
Índices: doc_estatus_tipo_pkey (id) UNIQUE.

#### public.doc_impuesto (S1 fila 998)
Columnas: id:bigint!; descripcion:character varying(255)!; tasa:numeric(15,4)!; id_con_catalogo:bigint; retencion:boolean D; id_cc_lista:bigint; descripcion_sat:character varying; acumula:boolean D; impuestolocal:boolean D; tasa_sat:numeric; tipo:integer D; id_doc_impuesto_tipo:bigint!; id_doc_impuesto_factor:bigint!; id_sat_retencion_tipo_impuesto:bigint; id_con_catalogo_afecta:bigint; id_fis_ietu_encabezado:bigint; id_con_catalogo_no_deducible:bigint; formula:text; observaciones:text D; codigo:character varying; definitivo:boolean D; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint.
- FOREIGN KEY `doc_impuesto_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cc_lista` (id_cc_lista) → public.cc_lista (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_afecta` (id_con_catalogo_afecta) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_no_deducible` (id_con_catalogo_no_deducible) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fis_ietu_encabezado` (id_fis_ietu_encabezado) → public.fis_ietu_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_retencion_tipo_impuesto` (id_sat_retencion_tipo_impuesto) → public.sat_retencion_tipo_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_impuesto_pkey` (id)
Índices: doc_impuesto_pkey (id) UNIQUE.

#### public.doc_permiso (S1 fila 1011)
Columnas: id_doc_tipo:bigint; id_rh_empleado:bigint; comentario:boolean D; id:bigint! D.
- FOREIGN KEY `fk_id_doc_tipo` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_permiso_pkey` (id)
Índices: doc_permiso_pkey (id) UNIQUE.

#### public.doc_relacion (S1 fila 1015)
Columnas: id:bigint! D; id_doc_venta_encabezado_origen:bigint; id_doc_venta_encabezado_destino:bigint; id_doc_compra_encabezado_origen:bigint; id_doc_compra_encabezado_destino:bigint; id_fin_movimiento_encabezado_origen:bigint; id_fin_movimiento_encabezado_destino:bigint; id_con_gasto_encabezado_origen:bigint; id_con_gasto_encabezado_destino:bigint; observaciones:character varying; id_mtto_orden_origen:bigint; id_mtto_orden_destino:bigint; id_log_planifica_origen:bigint; id_log_planifica_destino:bigint.
- FOREIGN KEY `doc_relacion_id_log_planifica_destino_fkey` (id_log_planifica_destino) → public.log_planifica (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `doc_relacion_id_log_planifica_origen_fkey` (id_log_planifica_origen) → public.log_planifica (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_gasto_encabezado_destino` (id_con_gasto_encabezado_destino) → public.con_gasto_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_gasto_encabezado_origen` (id_con_gasto_encabezado_origen) → public.con_gasto_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_compra_encabezado_destino` (id_doc_compra_encabezado_destino) → public.doc_compra_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_compra_encabezado_origen` (id_doc_compra_encabezado_origen) → public.doc_compra_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado_destino` (id_doc_venta_encabezado_destino) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado_origen` (id_doc_venta_encabezado_origen) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_movimiento_encabezado_destino` (id_fin_movimiento_encabezado_destino) → public.fin_movimiento_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_movimiento_encabezado_origen` (id_fin_movimiento_encabezado_origen) → public.fin_movimiento_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_mtto_orden_destino` (id_mtto_orden_destino) → public.mtto_orden (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_mtto_orden_origen` (id_mtto_orden_origen) → public.mtto_orden (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_relacion_pkey` (id)
Índices: doc_relacion_pkey (id) UNIQUE.

#### public.doc_tipo (S1 fila 1020)
Columnas: id:bigint!; descripcion:character varying(50)!; modulo:integer; folio:bigint D; prefijo:character varying; id_inv_almacen:bigint D; id_con_accion:bigint; id_inv_movimiento_tipo:bigint; contabiliza:boolean; id_fin_beneficiario_tipo:bigint; cheque:boolean D; pagocobro:boolean D; id_rpt_encabezado:bigint; incrementa:boolean! D; id_rpt_encabezado2:bigint; fecha_inicial:date; fecha_final:date; id_doc_tipo2:bigint; archivo:bytea; numero_aprobacion:character varying; archivo_nombre:character varying; anio_aprobacion:integer; numero_certificado:character varying; clave:character varying; id_doc_tipo_afecta:bigint; impresora:character varying D; folio_final:bigint D; id_doc_tipo_comprobante:bigint; fecha_vigencia:timestamp without time zone; certificado:bytea; usuario_pac:character varying; password_pac:character varying; maximo:numeric D; minimo:numeric D; folio_inicial:bigint D; id_doc_tipo_comprobante_sat:bigint; pac:integer D; pfx:bytea; pfx_pass:character varying; modificable:boolean D; id_doc_tipo_pac:bigint; recalcula:boolean D; id_conf_empresa:bigint! D; comprobante:boolean D; cer_pem:bytea; key_pem:bytea; multimoneda:boolean D; saldo_invertido:boolean D; cobro_referencia:boolean D; id_fin_moneda:bigint; id_doc_estatus2:bigint; devolucion:boolean D; id_conf_sucursal:bigint! D; id_cc_lista:bigint; boleto_inicial:bigint D; boleto_final:bigint D; traspaso:boolean D; id_inv_catalogo:bigint; sunat_firma:boolean D; requiere_proyecto:boolean D; orden:integer D; copias:integer D; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint; mostrar_existencia:boolean D; existencias:boolean D; imagen:bytea.
- FOREIGN KEY `doc_tipo_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cc_lista` (id_cc_lista) → public.cc_lista (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_conf_sucursal` (id_conf_sucursal) → public.conf_sucursal (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus2) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo` (id_doc_tipo2) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo_afecta` (id_doc_tipo_afecta) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo_comprobante` (id_doc_tipo_comprobante) → public.doc_tipo_comprobante (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo_comprobante_sat` (id_doc_tipo_comprobante_sat) → public.doc_tipo_comprobante_sat (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo_pac` (id_doc_tipo_pac) → public.doc_tipo_pac (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_beneficiario_tipo` (id_fin_beneficiario_tipo) → public.fin_beneficiario_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_moneda` (id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_almacen` (id_inv_almacen) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_catalogo` (id_inv_catalogo) → public.inv_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rpt_encabezado` (id_rpt_encabezado) → public.rpt_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rpt_encabezado2` (id_rpt_encabezado2) → public.rpt_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_tipo_pkey` (id)
- UNIQUE `descripcion` (descripcion)
Índices: descripcion (descripcion) UNIQUE; doc_tipo_pkey (id) UNIQUE.

#### public.doc_tipo_contabiliza (S1 fila 1026)
Columnas: id:bigint! D; id_doc_tipo:bigint!; id_doc_estatus:bigint!; id_con_accion:bigint!.
- FOREIGN KEY `fk_id_con_accion` (id_con_accion) → public.con_accion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_tipo_contabiliza_pkey` (id)
Índices: doc_tipo_contabiliza_pkey (id) UNIQUE.

#### public.doc_tipo_saldo (S1 fila 1033)
Columnas: id:bigint! D; id_doc_tipo:bigint!; id_inv_saldo_tipo:bigint!.
- FOREIGN KEY `fk_id_doc_tipo` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_saldo_tipo` (id_inv_saldo_tipo) → public.inv_saldo_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `doc_tipo_saldo_pkey` (id)
Índices: doc_tipo_saldo_pkey (id) UNIQUE.

#### public.estado (S1 fila 1190)
Columnas: id:bigint! D; descripcion:character varying(100)!; id_pais:bigint; clave:character varying(2); c_estado:character varying; codigo:character varying; codigo_ine:character varying; predeterminado:boolean D.
- FOREIGN KEY `fk_id_pais` (id_pais) → public.pais (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `estado_pkey` (id)
Índices: estado_pkey (id) UNIQUE.

#### public.fin_banco_catalogo (S1 fila 1218)
Columnas: id:bigint! D; descripcion:character varying; nombre:character varying; codigo:character varying; rfc:character varying(12); spei:boolean D; tef:boolean D; spid:boolean D.
- PRIMARY KEY `fin_banco_catalogo_pkey` (id)
Índices: fin_banco_catalogo_pkey (id) UNIQUE.

#### public.fin_moneda (S1 fila 1253)
Columnas: id:bigint!; descripcion:character varying(255)!; simbolo:character varying(10); simbolo2:character varying; operacion:integer! D; activa:boolean D.
- PRIMARY KEY `pk_id_moneda` (id)
Índices: pk_id_moneda (id) UNIQUE.

#### public.fin_moneda_valor (S1 fila 1257)
Columnas: id:bigint! D; id_fin_moneda:bigint!; fecha:date!; valor:numeric(10,4)!; ajuste:numeric D; tc_solventar:numeric D; fecha_registro:timestamp without time zone D.
- FOREIGN KEY `fk_id_fin_moneda` (id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_fin_moneda_valor` (id)
- UNIQUE `fin_moneda_valor_id_fin_moneda_fecha_key` (id_fin_moneda, fecha)
Índices: fin_moneda_valor_id_fin_moneda_fecha_key (id_fin_moneda, fecha) UNIQUE; pk_id_fin_moneda_valor (id) UNIQUE.

#### public.fin_movimiento_encabezado (S1 fila 1269)
Columnas: id:bigint!; fecha:date!; descripcion:character varying; folio:bigint!; cantidad:numeric!; id_fin_banco:bigint!; referencia:character varying; id_proveedor:bigint; id_cliente:bigint; id_rh_empleado:bigint; id_doc_tipo:bigint!; folio_cheque:integer; id_doc_estatus:bigint; ajuste:numeric D; imagen:bytea; id_con_poliza_encabezado:bigint; id_fin_banco_destino:bigint; anticipo:boolean! D; id_fin_concepto:bigint; tc:numeric D; cuenta_destino:character varying; id_fin_banco_catalogo:bigint; id_doc_cobro:bigint; comision:numeric D; uuid:character varying; uuid_total:numeric D; isr:numeric D; interes:numeric D; iva:numeric D; id_fin_movimiento_encabezado:bigint; uuid_pago_recibido:character varying; uuid_pago_fecha:date; uuid_pago_monto:numeric; uuid_pago_archivo:bytea; fecha_registro:timestamp without time zone; id_fin_movimiento_anticipo:bigint; cantidad_anticipo:numeric D; id_fin_transaccion_tipo:bigint; id_fin_proposito:bigint; tc_local:numeric D; folio_bajio:character varying; afectacion:date D; id_proveedor_factoraje:bigint; id_con_gasto_detalle:bigint; factoraje_gasto:numeric D.
- FOREIGN KEY `fin_movimiento_encabezado_id_con_gasto_detalle_fkey` (id_con_gasto_detalle) → public.con_gasto_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fin_movimiento_encabezado_id_fin_proposito_fkey` (id_fin_proposito) → public.fin_proposito (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fin_movimiento_encabezado_id_fin_transaccion_tipo_fkey` (id_fin_transaccion_tipo) → public.fin_transaccion_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fin_movimiento_encabezado_id_proveedor_factoraje_fkey` (id_proveedor_factoraje) → public.proveedor (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_poliza_encabezado` (id_con_poliza_encabezado) → public.con_poliza_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_cobro` (id_doc_cobro) → public.doc_cobro (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_banco` (id_fin_banco) → public.fin_banco (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_banco_catalogo` (id_fin_banco_catalogo) → public.fin_banco_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_banco_destino` (id_fin_banco_destino) → public.fin_banco (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_concepto` (id_fin_concepto) → public.fin_concepto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_movimiento_anticipo` (id_fin_movimiento_anticipo) → public.fin_movimiento_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_movimiento_encabezado` (id_fin_movimiento_encabezado) → public.fin_movimiento_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_proveedor` (id_proveedor) → public.proveedor (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_fin_movimiento_encabezado` (id)
- UNIQUE `uq_fin_movimiento_encabezado_folio` (id_doc_tipo, folio)
Índices: pk_id_fin_movimiento_encabezado (id) UNIQUE; uq_fin_movimiento_encabezado_folio (id_doc_tipo, folio) UNIQUE.

#### public.fin_movimiento_estatus (S1 fila 1274)
Columnas: id_fin_movimiento_encabezado:bigint!; id_doc_estatus:bigint! D; id_rh_empleado:bigint!; fecha:timestamp without time zone! D; id:bigint! D; descripcion:character varying; referencia:character varying; id_doc_estatus_causa:bigint; id_con_poliza_encabezado:bigint.
- FOREIGN KEY `fk_id_con_poliza_encabezado` (id_con_poliza_encabezado) → public.con_poliza_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus_causa` (id_doc_estatus_causa) → public.doc_estatus_causa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_movimiento_encabezado` (id_fin_movimiento_encabezado) → public.fin_movimiento_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `fin_movimiento_estatus_pkey` (id)
Índices: fin_movimiento_estatus_pkey (id) UNIQUE.

#### public.fin_movimiento_venta_referencia (S1 fila 1283)
Columnas: id_fin_movimiento_encabezado:bigint!; id_doc_venta_encabezado:bigint!; importe:numeric(18,2)!; id:bigint! D.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_movimiento_encabezado` (id_fin_movimiento_encabezado) → public.fin_movimiento_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_fin_movimiento_venta_referencia` (id)
Índices: pk_id_fin_movimiento_venta_referencia (id) UNIQUE.

#### public.fin_prestamo_tabla (S1 fila 1295)
Columnas: id:bigint! D; id_fin_prestamo:bigint!; numero:integer; saldo:numeric; interes:numeric; amortizacion:numeric; fecha:date; id_doc_venta_encabezado:bigint.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_prestamo` (id_fin_prestamo) → public.fin_prestamo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `fin_prestamo_tabla_pkey` (id)
Índices: fin_prestamo_tabla_pkey (id) UNIQUE.

#### public.fin_programacion_cobros (S1 fila 1297)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint; id_doc_estatus:bigint; id_rh_empleado:bigint; fecha:timestamp without time zone D; cobro:date; importe:numeric.
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `fin_programacion_cobros_pkey` (id)
Índices: fin_programacion_cobros_pkey (id) UNIQUE.

#### public.fin_venta_agrupar (S1 fila 1305)
Columnas: id_doc_venta_encabezado:bigint!; id_rh_empleado:bigint!; importe:numeric(18,2)!; id:bigint! D.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `fin_venta_agrupar_pkey` (id)
Índices: fin_venta_agrupar_pkey (id) UNIQUE.

#### public.fin_venta_auxiliar (S1 fila 1307)
Columnas: id:bigint! D; id_doc_venta_encabezado:bigint!; id_fin_movimiento_encabezado:bigint; fecha:date; saldo:numeric.
- CHECK `fin_venta_auxiliar_saldo_check` (saldo); expresión no reproducida
- FOREIGN KEY `fin_venta_auxiliar_id_doc_venta_encabezado_fkey` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fin_venta_auxiliar_id_fin_movimiento_encabezado_fkey` (id_fin_movimiento_encabezado) → public.fin_movimiento_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `fin_venta_auxiliar_pkey` (id)
Índices: fin_venta_auxiliar_pkey (id) UNIQUE.

#### public.hos_admision (S1 fila 1377)
Columnas: id:bigint! D; fecha_inicial:date; fecha_final:date; hora_inicial:time without time zone; hora_final:time without time zone; id_hos_paciente:bigint; id_hos_cama:bigint; importe:numeric D; autorizacion:character varying; diagnostico:character varying; motivos:character varying; laboratorio:character varying; observaciones:character varying; id_hos_medico:bigint; id_hos_medico_tratante:bigint; id_rh_empleado:bigint; id_doc_estatus:bigint D; fecha_hos_cama:timestamp without time zone.
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_cama` (id_hos_cama) → public.hos_cama (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_medico` (id_hos_medico) → public.hos_medico (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_medico_tratante` (id_hos_medico_tratante) → public.hos_medico (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_paciente` (id_hos_paciente) → public.hos_paciente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `hos_admision_pkey` (id)
Índices: hos_admision_pkey (id) UNIQUE.

#### public.hos_paciente (S1 fila 1461)
Columnas: id:bigint! D; curp:character varying; nombre:character varying; paterno:character varying; materno:character varying; nivel_socioeconomico:character varying; vivienda:character varying; tipo_sanguineo:character varying; discapacidad:character varying; grupo_etnico:character varying; religion:bigint; paciente:character varying; id_hos_seguro_empresa:bigint; telefono:character varying; sexo:character varying; calle:character varying; fechanaci:date; numeroext:character varying; estadomat:character varying; colonia:character varying; cp:character varying; ocupacion:character varying; correo:character varying; medicacion:character varying; notas:character varying; id_cliente:bigint!; imagen:bytea; id_municipio:bigint; numero:character varying; id_rh_estado_civil:bigint; ficha:character varying.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_municipio` (id_municipio) → public.municipio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_estado_civil` (id_rh_estado_civil) → public.rh_estado_civil (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_paciente` (id)
Índices: pk_id_paciente (id) UNIQUE.

#### public.inv_almacen (S1 fila 1531)
Columnas: id:bigint! D; descripcion:character varying(255); ubicacion:character varying(255); id_con_catalogo:bigint!; imagen:bytea; id_cc_lista:bigint; id_inv_almacen_valuacion:bigint! D; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint.
- FOREIGN KEY `fk_id_cc_lista` (id_cc_lista) → public.cc_lista (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo` (id_con_catalogo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_almacen_valuacion` (id_inv_almacen_valuacion) → public.inv_almacen_valuacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_almacen_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_inv_almacen` (id)
- UNIQUE `uq_inv_almacen` (id)
Índices: pk_id_inv_almacen (id) UNIQUE; uq_inv_almacen (id) UNIQUE.

#### public.inv_catalogo (S1 fila 1552)
Columnas: id:bigint! D; descripcion:character varying(255)!; id_padre:bigint; cuenta:character varying; final:boolean; id_con_catalogo_venta:bigint; id_con_catalogo_costo:bigint; id_con_catalogo_compra:bigint; barra:boolean! D; imagen:bytea; id_cc_lista_venta:bigint; id_cc_lista_costo:bigint; id_cc_lista_compra:bigint; impresora:character varying; hijo:boolean D; id_con_presupuesto_clasifica:bigint; observaciones:text; comision:numeric D; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint; tumbnail:bytea.
- FOREIGN KEY `fk_id_cc_lista_compra` (id_cc_lista_compra) → public.cc_lista (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cc_lista_costo` (id_cc_lista_costo) → public.cc_lista (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cc_lista_venta` (id_cc_lista_venta) → public.cc_lista (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_compra` (id_con_catalogo_compra) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_costo` (id_con_catalogo_costo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_venta` (id_con_catalogo_venta) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_presupuesto_clasifica` (id_con_presupuesto_clasifica) → public.con_presupuesto_clasifica (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_catalogo_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `inv_catalogo_pkey` (id)
Índices: inv_catalogo_pkey (id) UNIQUE; uq_inv_catalogo (id) UNIQUE.

#### public.inv_costo (S1 fila 1556)
Columnas: id_inv_existencia:bigint!; costo:numeric!; existencia:numeric!; id_doc_compra_encabezado:bigint; id_inv_movimiento_encabezado:bigint; id_doc_venta_encabezado:bigint.
- FOREIGN KEY `fk_id_doc_compra_encabezado` (id_doc_compra_encabezado) → public.doc_compra_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_existencia` (id_inv_existencia) → public.inv_existencia (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_movimiento_encabezado` (id_inv_movimiento_encabezado) → public.inv_movimiento_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION

#### public.inv_costo_venta (S1 fila 1561)
Columnas: id_inv_existencia:bigint!; costo:numeric!; existencia:numeric!; id_doc_compra_encabezado:bigint; id_doc_venta_encabezado:bigint!; id_inv_movimiento_encabezado:bigint; id_doc_produccion_encabezado:bigint.
- FOREIGN KEY `fk_id_doc_produccion_encabezado` (id_doc_produccion_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_inv_existencia` (id_inv_existencia) → public.inv_existencia (id); DELETE NO ACTION, UPDATE NO ACTION

#### public.inv_existencia (S1 fila 1572)
Columnas: id_inv_producto:bigint!; id_inv_almacen:bigint!; existencia:numeric(15,5)! D; retenido:numeric(15,5)! D; id:bigint! D; produccion:numeric! D; backorder:numeric D; consignacion:numeric D.
- FOREIGN KEY `fk_id_inv_almacen` (id_inv_almacen) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_inv_existencia` (id)
Índices: pk_id_inv_existencia (id) UNIQUE.

#### public.inv_existencia_sobregiro (S1 fila 1579)
Columnas: id_inv_producto:bigint!; id_doc_venta_encabezado:bigint!; cantidad:numeric! D.
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION

#### public.inv_impuesto_venta (S1 fila 1588)
Columnas: id_inv_producto:bigint!; id_doc_impuesto:bigint!.
- FOREIGN KEY `id_doc_impuesto` (id_doc_impuesto) → public.doc_impuesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- UNIQUE `uq_producto_impuesto_venta` (id_inv_producto, id_doc_impuesto)
Índices: uq_producto_impuesto_venta (id_inv_producto, id_doc_impuesto) UNIQUE.

#### public.inv_ingrediente_detalle (S1 fila 1589)
Columnas: id:bigint! D; id_inv_ingrediente_encabezado:bigint!; id_inv_producto:bigint!; cantidad:numeric! D; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint.
- FOREIGN KEY `fk_id_inv_ingrediente_encabezado` (id_inv_ingrediente_encabezado) → public.inv_ingrediente_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_ingrediente_detalle_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_inv_ingrediente_detalle` (id)
Índices: pk_id_inv_ingrediente_detalle (id) UNIQUE.

#### public.inv_ingrediente_encabezado (S1 fila 1591)
Columnas: id:bigint! D; descripcion:character varying; id_inv_producto:bigint!; observaciones:boolean D; componentes:boolean D; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint.
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_ingrediente_encabezado_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_inv_ingrediente_encabezado` (id)
Índices: pk_id_inv_ingrediente_encabezado (id) UNIQUE.

#### public.inv_precio (S1 fila 1610)
Columnas: id:bigint!; descripcion:character varying(50)!.
- PRIMARY KEY `inv_precio_pkey` (id)
- UNIQUE `uq_inv_precio` (id)
Índices: inv_precio_pkey (id) UNIQUE; uq_inv_precio (id) UNIQUE.

#### public.inv_precio_funcion (S1 fila 1613)
Columnas: id:bigint! D; descripcion:character varying; funcion:text.
- PRIMARY KEY `inv_precio_funcion_pkey` (id)
Índices: inv_precio_funcion_pkey (id) UNIQUE.

#### public.inv_precio_funcion_producto (S1 fila 1615)
Columnas: id:bigint! D; id_inv_precio_funcion:bigint!; id_inv_producto:bigint!.
- FOREIGN KEY `fk_id_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_precio_funcion` (id_inv_precio_funcion) → public.inv_precio_funcion (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `inv_precio_funcion_producto_pkey` (id)
Índices: inv_precio_funcion_producto_pkey (id) UNIQUE.

#### public.inv_precio_producto (S1 fila 1617)
Columnas: id_inv_producto:bigint!; id_inv_almacen:bigint!; id_inv_precio:bigint!; precio:numeric(15,5)! D; funcion:text; id:bigint! D; id_fin_moneda:bigint; fecha:timestamp without time zone D; id_rh_empleado:bigint; mayoreo1:numeric D; mayoreo2:numeric D; mayoreo3:numeric D; mayoreo4:numeric D; utilidad1:numeric D; utilidad2:numeric D; utilidad3:numeric D; utilidad4:numeric D; fijo1:numeric D; fijo2:numeric D; fijo3:numeric D; fijo4:numeric D.
- FOREIGN KEY `fk_almacen` (id_inv_almacen) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_moneda` (id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_precio` (id_inv_precio) → public.inv_precio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_inv_precio_producto` (id)
- UNIQUE `uq_precio_unico` (id_inv_producto, id_inv_almacen, id_inv_precio, id_fin_moneda)
Índices: pk_id_inv_precio_producto (id) UNIQUE; uq_precio_unico (id_inv_producto, id_inv_almacen, id_inv_precio, id_fin_moneda) UNIQUE.

#### public.inv_precio_producto_cliente (S1 fila 1622)
Columnas: id_inv_producto:bigint!; id_cliente:bigint; fecha:date!; precio:numeric!; id_cliente_convenio:bigint; codigo:character varying; descripcion:character varying; id:bigint! D; id_cliente_domicilio:bigint; id_producto_unidad:bigint; id_inv_precio_producto_clasifica:bigint; id_inv_precio_producto_agrupa:bigint.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_convenio` (id_cliente_convenio) → public.cliente_convenio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_domicilio` (id_cliente_domicilio) → public.cliente_domicilio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_precio_producto_clasifica` (id_inv_precio_producto_clasifica) → public.inv_precio_producto_clasifica (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_producto_unidad` (id_producto_unidad) → public.producto_unidad (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_inv_precio_producto_cliente` (id)
- UNIQUE `inv_precio_producto_cliente_id_inv_producto_id_cliente_key` (id_inv_producto, id_cliente)
Índices: inv_precio_producto_cliente_id_inv_producto_id_cliente_key (id_inv_producto, id_cliente) UNIQUE; pk_id_inv_precio_producto_cliente (id) UNIQUE.

#### public.inv_producto (S1 fila 1648)
Columnas: id:bigint! D; id_producto_unidad_entrada:integer; factor_conversion:numeric! D; tiempo_surtido:integer; stock_maximo:double precision; stock_minimo:double precision; id_costeo:integer; id_inv_producto_tipo:bigint; observaciones:text; comision:numeric; descripcion:character varying!; id_producto_unidad_salida:integer; id_catalogo:bigint; promocion:double precision! D; utilidad:numeric D; marca:character varying; modelo:character varying; paisorigen:character varying; puntoventa:boolean; imagen:bytea; costo:numeric; existencia:numeric; descuento_maximo:numeric D; precio_sugerido:numeric D; id_moneda:bigint; informacion:text; puntos:numeric! D; imagen_grande:bytea; id_inv_estatus:bigint!; fecha_estatus:date; duracion:integer D; tipo_duracion:integer D; id_inv_producto_renovacion:bigint; costo_produccion:numeric! D; id_prd_lineas:bigint; importacion:boolean D; id_producto_padre:bigint; id_con_activo:bigint; id_inv_almacen_afecta:bigint; precioabierto:boolean D; fecha_inicial:date; fecha_final:date; fraccionarancelaria:character varying; dimensiones:character varying; relacion_alumno:boolean D; acumula:boolean D; descripcion_alterna:character varying; recarga:boolean D; periodicidad:boolean D; vencimiento:boolean D; funcion_vencimiento:text; id_rh_empleado:bigint; anticipo:boolean D; ordencompra:boolean D; compra:boolean D; venta:boolean D; serie:boolean D; id_inv_ubicacion:bigint D; id_proveedor:bigint; compra_minima:numeric D; compra_intervalo:numeric D; id_prd_planifica_clasifica:bigint D; id_cliente:bigint; numero_parte:character varying; id_inv_linea:bigint; tal_equipo:boolean D; ren_equipo:boolean D; id_sat_claveprodserv:bigint; consumo:boolean D; id_con_catalogo:bigint; contenidonacional:numeric D; certificado:boolean D; id_cc_catalogo:bigint; id_fin_moneda:bigint D; id_sat_fraccionarancelaria:bigint; ctrl_pedimento:boolean D; ctrl_serie:boolean D; ctrl_lote:boolean D; ctrl_fecha_fabricacion:boolean D; ctrl_fecha_caducidad:boolean D; ctrl_fecha_pedimento:boolean D; id_fin_agrupador:bigint; id_con_catalogo_venta:bigint; id_con_catalogo_costo:bigint; refaccion:boolean D; combustible:boolean D; id_hos_sustancia:bigint; id_hos_medicamento_grupo:bigint; id_hos_medicamento_tipo:bigint; id_hos_medicamento_nivel:bigint; id_hos_medicamento_forma:bigint; id_hos_medicamento_cuadro:bigint; id_hos_via_administracion:bigint; id_hos_medicamento_titular:bigint; id_hos_medicamento_fabricante:bigint; id_hos_sistema_organico:bigint; id_hos_medicamento_clasifica:bigint; medicamento_descripcion:character varying; medicamento_registro_ssa:character varying; medicamento_concentracion:character varying; medicamento_presentacion:character varying; medicamento_indicacion:character varying; medicamento_indicacion_otra:character varying; medicamento_codigo:character varying; medicamento_contraindicacion:character varying; medicamento_distintivo:character varying; medicamento_controlado:boolean D; factor_conversion_sale:numeric! D; basecompra:boolean D; hora_cargo:time without time zone D; caracteristica:boolean D; division:boolean D; kilocalorias:numeric D; hidratos:numeric D; proteinas:numeric D; lipidos:numeric D; consumo_directo:boolean D; costo_lista:numeric D; presentacion:numeric D; codigo_compuesto:boolean D; fibra:numeric D; id_producto_unidad_equivale:bigint; id_producto_unidad_equivale_detalle_entrada:bigint; id_producto_unidad_equivale_detalle_salida:bigint; id_producto_unidad_equivale_detalle_producto:bigint; codigo_serie:boolean D; largo:numeric D; ancho:numeric D; alto:numeric D; peso:numeric D; id_producto_unidad_peso:bigint; volumen:numeric D; id_producto_unidad_volumen:bigint; id_producto_unidad_tamano:bigint; id_sat_claveprodservcp:bigint; id_sat_tipoembalaje:bigint; id_sat_materialpeligroso:bigint; vitaminaa:numeric D; vitaminac:numeric D; calcio:numeric D; hierro:numeric D; grasassaturadas:numeric D; grasastrans:numeric D; colesterol:numeric D; sal:numeric D; sodio:numeric D; potacio:numeric D; azucares:numeric D; tamanoporcion:numeric D; porcionesenvase:numeric D; cuenta:character varying D; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint; id_inv_empaque_forma:bigint D; id_inv_empaque_material:bigint D; diametro:numeric D; arrendamiento:boolean D.
- CHECK `chk_factor_conversion` (factor_conversion); expresión no reproducida
- FOREIGN KEY `fk_id_cc_catalogo` (id_cc_catalogo) → public.cc_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_activo` (id_con_activo) → public.con_activo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo` (id_con_catalogo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_costo` (id_con_catalogo_costo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_venta` (id_con_catalogo_venta) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_agrupador` (id_fin_agrupador) → public.fin_agrupador (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_moneda` (id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_medicamento_clasifica` (id_hos_medicamento_clasifica) → public.hos_medicamento_clasifica (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_medicamento_cuadro` (id_hos_medicamento_cuadro) → public.hos_medicamento_cuadro (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_medicamento_fabricante` (id_hos_medicamento_fabricante) → public.hos_medicamento_fabricante (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_medicamento_forma` (id_hos_medicamento_forma) → public.hos_medicamento_forma (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_medicamento_grupo` (id_hos_medicamento_grupo) → public.hos_sustancia (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_medicamento_nivel` (id_hos_medicamento_nivel) → public.hos_medicamento_nivel (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_medicamento_tipo` (id_hos_medicamento_tipo) → public.hos_medicamento_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_medicamento_titular` (id_hos_medicamento_titular) → public.hos_medicamento_titular (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_sistema_organico` (id_hos_sistema_organico) → public.hos_sistema_organico (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_sustancia` (id_hos_sustancia) → public.hos_sustancia (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_hos_via_administracion` (id_hos_via_administracion) → public.hos_via_administracion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_almacen` (id_inv_almacen_afecta) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_catalogo` (id_catalogo) → public.inv_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_estatus` (id_inv_estatus) → public.inv_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_linea` (id_inv_linea) → public.inv_linea (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto_padre` (id_producto_padre) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto_renovacion` (id_inv_producto_renovacion) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_ubicacion` (id_inv_ubicacion) → public.inv_ubicacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_prd_lineas` (id_prd_lineas) → public.prd_lineas (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_prd_planifica_clasifica` (id_prd_planifica_clasifica) → public.prd_planifica_clasifica (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_producto_unidad_entrada` (id_producto_unidad_entrada) → public.producto_unidad (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_producto_unidad_salida` (id_producto_unidad_salida) → public.producto_unidad (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_proveedor` (id_proveedor) → public.proveedor (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_claveprodserv` (id_sat_claveprodserv) → public.sat_claveprodserv (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_fraccionarancelaria` (id_sat_fraccionarancelaria) → public.sat_fraccionarancelaria (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_producto_id_inv_empaque_forma_fkey` (id_inv_empaque_forma) → public.inv_empaque_forma (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_producto_id_inv_empaque_material_fkey` (id_inv_empaque_material) → public.inv_empaque_material (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_producto_id_producto_unidad_equivale_detalle_entrada_fkey` (id_producto_unidad_equivale_detalle_entrada) → public.producto_unidad_equivale_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_producto_id_producto_unidad_equivale_detalle_producto_fkey` (id_producto_unidad_equivale_detalle_producto) → public.producto_unidad_equivale_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_producto_id_producto_unidad_equivale_detalle_salida_fkey` (id_producto_unidad_equivale_detalle_salida) → public.producto_unidad_equivale_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_producto_id_producto_unidad_equivale_fkey` (id_producto_unidad_equivale) → public.producto_unidad_equivale (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_producto_id_producto_unidad_peso_fkey` (id_producto_unidad_peso) → public.producto_unidad (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_producto_id_producto_unidad_tamano_fkey` (id_producto_unidad_tamano) → public.producto_unidad (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_producto_id_producto_unidad_volumen_fkey` (id_producto_unidad_volumen) → public.producto_unidad (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_producto_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_producto_id_sat_claveprodservcp_fkey` (id_sat_claveprodservcp) → public.sat_claveprodservcp (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_producto_id_sat_materialpeligroso_fkey` (id_sat_materialpeligroso) → public.sat_materialpeligroso (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_producto_id_sat_tipoembalaje_fkey` (id_sat_tipoembalaje) → public.sat_tipoembalaje (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `inv_producto_pkey` (id)
- UNIQUE `uq_inv_producto` (id)
Índices: inv_producto_pkey (id) UNIQUE; uq_inv_producto (id) UNIQUE; uq_inv_producto_descripcion_normalizada ([expresión]) UNIQUE parcial.

#### public.inv_producto_catalogo (S1 fila 1655)
Columnas: id:bigint! D; id_inv_producto:bigint!; id_inv_catalogo:bigint!.
- FOREIGN KEY `fk_id_inv_catalogo` (id_inv_catalogo) → public.inv_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `inv_producto_catalogo_pkey` (id)
Índices: inv_producto_catalogo_pkey (id) UNIQUE.

#### public.inv_producto_codigo (S1 fila 1659)
Columnas: id_inv_producto:bigint!; codigo:character varying!; id_producto_unidad_equivale_detalle:bigint!; id:bigint! D.
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_producto_codigo_id_producto_unidad_equivale_detalle_fkey` (id_producto_unidad_equivale_detalle) → public.producto_unidad_equivale_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `inv_producto_codigo_pkey` (id)
- UNIQUE `uq_codigo` (codigo)
Índices: inv_producto_codigo_pkey (id) UNIQUE; uq_codigo (codigo) UNIQUE.

#### public.inv_propiedad (S1 fila 1699)
Columnas: id:bigint! D; descripcion:character varying; id_inv_propiedad_tipo:bigint; activa:boolean D.
- FOREIGN KEY `fk_id_inv_propiedad_tipo` (id_inv_propiedad_tipo) → public.inv_propiedad_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_inv_propiedad` (id)
Índices: pk_id_inv_propiedad (id) UNIQUE.

#### public.inv_saldo (S1 fila 1706)
Columnas: id:bigint! D; id_inv_producto:bigint!; id_inv_almacen:bigint!; id_con_periodo:bigint!; id_periodo:bigint!; id_con_periodo_estatus:bigint!; saldo_inicial:numeric! D; saldo_final:numeric! D.
- FOREIGN KEY `fk_id_con_periodo` (id_con_periodo) → public.con_periodo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_periodo_estatus` (id_con_periodo_estatus) → public.con_periodo_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_almacen` (id_inv_almacen) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_periodo` (id_periodo) → public.periodo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `inv_saldo_pkey` (id)
Índices: inv_saldo_pkey (id) UNIQUE.

#### public.inv_saldo_tipo (S1 fila 1708)
Columnas: id:bigint! D; descripcion:character varying; aumenta:boolean! D; id_inv_almacen:bigint!; ajusta:boolean D; existencia:boolean D; pedido:boolean D; produccion:boolean D; preparado:boolean D; consignacion:boolean D; backorder:boolean D; factor_conversion_entra:boolean D; factor_conversion_sale:boolean D; aumenta_multialmacen:boolean! D; traspaso:boolean D; id_inv_almacen_destino:bigint.
- FOREIGN KEY `fk_id_inv_almacen` (id_inv_almacen) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_almacen_destino` (id_inv_almacen_destino) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `inv_saldo_tipo_pkey` (id)
Índices: inv_saldo_tipo_pkey (id) UNIQUE.

#### public.inv_stock (S1 fila 1710)
Columnas: id:bigint! D; id_inv_producto:bigint!; id_inv_almacen:bigint!; id_inv_ubicacion:bigint! D; existencia:numeric D; pedido:numeric D; produccion:numeric D; preparado:numeric D; consignacion:numeric D; modificado:boolean; saldo_ml:numeric D; saldo_me:numeric D; backorder:numeric D; valuacion_ml:numeric D; valuacion_me:numeric D.
- CHECK `chk_valuacion_me` (valuacion_me); expresión no reproducida
- CHECK `chk_valuacion_ml` (valuacion_ml); expresión no reproducida
- FOREIGN KEY `fk_id_inv_almacen` (id_inv_almacen) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_ubicacion` (id_inv_ubicacion) → public.inv_ubicacion (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `inv_stock_pkey` (id)
- UNIQUE `id_unicos` (id_inv_producto, id_inv_almacen, id_inv_ubicacion)
Índices: idx_inv_stock (id_inv_producto, id_inv_almacen); idx_inv_stock_unique (id_inv_producto, id_inv_almacen); id_unicos (id_inv_producto, id_inv_almacen, id_inv_ubicacion) UNIQUE; inv_stock_pkey (id) UNIQUE.

#### public.inv_stock_auxiliar (S1 fila 1711)
Columnas: id:bigint! D; id_inv_stock:bigint!; id_doc_compra_origen:bigint; id_doc_compra_detalle:bigint; id_doc_venta_detalle:bigint; entra:numeric D; sale:numeric D; existencia:numeric D; id_doc_compra_estatus:bigint; id_doc_venta_estatus:bigint; id_fin_moneda:bigint; tc:numeric D; importe_ml:numeric D; importe_me:numeric D; saldo_ml:numeric D; saldo_me:numeric D; costo_ml:numeric D; costo_me:numeric D; precio_tc:numeric D; precio_ml:numeric D; precio_me:numeric D; precio_id_fin_moneda:bigint; precio_descuento:numeric D; ctrl_pedimento:character varying; ctrl_serie:character varying; ctrl_lote:character varying; ctrl_fecha_fabricacion:date; ctrl_fecha_caducidad:date; ctrl_fecha_pedimento:date; id_inv_producto:bigint; id_inv_almacen:bigint; id_inv_ubicacion:bigint D; pedido:numeric D; produccion:numeric D; preparado:numeric D; consignacion:numeric D; id_inv_stock_auxiliar:bigint; backorder:numeric D; id_cliente:bigint; costo_promedio:numeric; saldo_promedio:numeric; fecha_entrega:date; saldo:numeric D; valuacion_ml:numeric D; valuacion_me:numeric D; gobierno:boolean D; pedido_saldo:numeric D; backorder_saldo:numeric D; produccion_saldo:numeric D; consignacion_saldo:numeric D; cerrado:boolean D; id_crm_proyecto:bigint; id_inv_stock_auxiliar_reversa:bigint.
- CHECK `chk_existencia` (existencia); expresión no reproducida
- CHECK `chk_saldo` (saldo); expresión no reproducida
- CHECK `chk_valuacion_me` (valuacion_me); expresión no reproducida
- CHECK `chk_valuacion_ml` (valuacion_ml); expresión no reproducida
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_compra_detalle` (id_doc_compra_detalle) → public.doc_compra_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_compra_estatus` (id_doc_compra_estatus) → public.doc_compra_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_compra_origen` (id_doc_compra_origen) → public.doc_compra_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_estatus` (id_doc_venta_estatus) → public.doc_venta_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_moneda` (id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_stock` (id_inv_stock) → public.inv_stock (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_stock_auxiliar` (id_inv_stock_auxiliar) → public.inv_stock_auxiliar (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_inv_stock_auxiliar_reversa` (id_inv_stock_auxiliar_reversa) → public.inv_stock_auxiliar (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_precio_id_fin_moneda` (precio_id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `inv_stock_auxiliar_id_crm_proyecto_fkey` (id_crm_proyecto) → public.crm_proyecto (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `inv_stock_auxiliar_pkey` (id)
Índices: idx_id_inv_stock (id_inv_stock); idx_inv_stock_auxiliar_compra_estatus (id_doc_compra_detalle, id_doc_compra_estatus, id_inv_almacen) parcial; inv_stock_auxiliar_pkey (id) UNIQUE; uk_inv_stock_auxiliar_reversa (id_inv_stock_auxiliar_reversa) UNIQUE parcial.

#### public.municipio (S1 fila 1788)
Columnas: descripcion:character varying(255)!; id:bigint! D; id_estado:bigint!; predeterminado:boolean D; c_municipio:character varying D.
- FOREIGN KEY `fk_id_estado` (id_estado) → public.estado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_municipio` (id)
Índices: pk_id_municipio (id) UNIQUE.

#### public.nom_nomina (S1 fila 1823)
Columnas: id:bigint!; descripcion:character varying; id_rh_tabla:bigint; id_nom_periodo:bigint!; id_rh_departamento:bigint; empleados:boolean! D; id_con_poliza_encabezado:bigint; id_nom_nomina_tipo:bigint; id_doc_estatus:bigint D; fecha_pago:date; id_nom_nomina_certificado:bigint D; id_fin_moneda:bigint D; fecha:timestamp without time zone D; id_conf_empresa:bigint D; id_crm_proyecto:bigint; id_con_periodo:bigint; id_doc_venta_encabezado:bigint; id_sat_nomina_tipo:bigint D; salario:numeric D; sdi:numeric D; dias:numeric D; id_doc_cobro_sat:bigint; afectacion:date D.
- FOREIGN KEY `fk_id_con_periodo` (id_con_periodo) → public.con_periodo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_poliza_encabezado` (id_con_poliza_encabezado) → public.con_poliza_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_conf_empresa` (id_conf_empresa) → public.conf_empresa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_proyecto` (id_crm_proyecto) → public.crm_proyecto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_cobro_sat` (id_doc_cobro_sat) → public.doc_cobro_sat (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_moneda` (id_fin_moneda) → public.fin_moneda (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_nom_nomina_certificado` (id_nom_nomina_certificado) → public.nom_nomina_certificado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_nom_nomina_tipo` (id_nom_nomina_tipo) → public.nom_nomina_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_departamento` (id_rh_departamento) → public.rh_departamento (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_tabla` (id_rh_tabla) → public.rh_tabla (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_nomina_tipo` (id_sat_nomina_tipo) → public.sat_nomina_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `nom_nomina_pkey` (id)
Índices: nom_nomina_pkey (id) UNIQUE.

#### public.nom_prenomina_percepcion (S1 fila 1857)
Columnas: id_nom_nomina:bigint!; id_rh_empleado:bigint!; id_nom_percepcion:bigint!; importe:numeric(15,2)!; dias:numeric!; id:bigint! D; importe_exento:numeric D; id_nom_nomina_sat:bigint; importe_integra:numeric D; id_nom_nomina_empleado:bigint; id_crm_proyecto:bigint; importe_produccion:numeric D; subsidiocausado:numeric D; salario:numeric; sdi:numeric.
- FOREIGN KEY `fk_id_crm_proyecto` (id_crm_proyecto) → public.crm_proyecto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_nom_nomina` (id_nom_nomina) → public.nom_nomina (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_nom_nomina_empleado` (id_nom_nomina_empleado) → public.nom_nomina_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_nom_nomina_sat` (id_nom_nomina_sat) → public.nom_nomina_sat (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_nom_percepcion` (id_nom_percepcion) → public.nom_percepcion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_nom_prenomina_percepcion` (id)
Índices: pk_id_nom_prenomina_percepcion (id) UNIQUE.

#### public.org_mensaje (S1 fila 1906)
Columnas: id:bigint! D; descripcion:character varying; id_rh_empleado:bigint!; id_org_mensaje_estatus:bigint D; formulario:character varying; id2:bigint; id_rh_empleado_origen:bigint; id_frm_informacion:bigint; id_doc_compra_encabezado:bigint; id_doc_venta_encabezado:bigint; id_con_poliza_encabezado:bigint; id_fin_movimiento_encabezado:bigint; fecha:timestamp without time zone D; id_crm_proyecto_comentario:bigint; id_crm_proyecto:bigint; id_clb_membresia_comentario:bigint; id_pe_alumno_comentario:bigint; id_crm_oportunidad_comentario:bigint; id_doc_compra_comentario:bigint; id_crm_incidencia:bigint; error_envio:text; correo:boolean D; id_rh_empleado_historial:bigint; correo_direccion:character varying; id_con_presupuesto_traspaso:bigint; id_doc_tipo:bigint; id_documento:bigint; titulo:character varying; correo_personal:character varying.
- FOREIGN KEY `fk_id_con_poliza_encabezado` (id_con_poliza_encabezado) → public.con_poliza_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_proyecto` (id_crm_proyecto) → public.crm_proyecto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_crm_proyecto_comentario` (id_crm_proyecto_comentario) → public.crm_proyecto_comentario (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_compra_encabezado` (id_doc_compra_encabezado) → public.doc_compra_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_encabezado` (id_doc_venta_encabezado) → public.doc_venta_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_movimiento_encabezado` (id_fin_movimiento_encabezado) → public.fin_movimiento_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_frm_informacion` (id_frm_informacion) → public.frm_informacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_org_mensaje_estatus` (id_org_mensaje_estatus) → public.org_mensaje_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado_origen` (id_rh_empleado_origen) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `org_mensaje_id_clb_membresia_comentario_fkey` (id_clb_membresia_comentario) → public.clb_membresia_comentario (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `org_mensaje_id_con_presupuesto_traspaso_fkey` (id_con_presupuesto_traspaso) → public.con_presupuesto_traspaso (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `org_mensaje_id_crm_incidencia_fkey` (id_crm_incidencia) → public.crm_incidencia (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `org_mensaje_id_crm_oportunidad_comentario_fkey` (id_crm_oportunidad_comentario) → public.crm_oportunidad_comentario (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `org_mensaje_id_doc_compra_comentario_fkey` (id_doc_compra_comentario) → public.doc_compra_comentario (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `org_mensaje_id_doc_tipo_fkey` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `org_mensaje_id_pe_alumno_comentario_fkey` (id_pe_alumno_comentario) → public.pe_alumno_comentario (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `org_mensaje_id_rh_empleado_historial_fkey` (id_rh_empleado_historial) → public.rh_empleado_historial (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_org_mensaje` (id)
Índices: idx_org_mensaje_correo_pendiente (id_rh_empleado, fecha) parcial; idx_org_mensaje_empleado_estatus_fecha (id_rh_empleado, id_org_mensaje_estatus, fecha); pk_id_org_mensaje (id) UNIQUE.

#### public.pais (S1 fila 1919)
Columnas: id:bigint! D; descripcion:character varying; iso_num:integer; iso_2:character varying(2); iso_3:character varying(3); c_pais:character varying; predeterminado:boolean D; idioma:character varying(2) D; codigo_tel:character varying(4).
- PRIMARY KEY `pk_id_pais` (id)
Índices: pk_id_pais (id) UNIQUE.

#### public.pe_alumno (S1 fila 1929)
Columnas: id:bigint! D; nombre:character varying; paterno:character varying; materno:character varying; nacimiento:date; rfc:character varying; curp:character varying; calle:character varying; num_ext:character varying; num_int:character varying; colonia:character varying; id_municipio:bigint; sexo:bigint; imagen:bytea; matricula:character varying; beca:numeric! D; id_cliente:bigint; clave:character varying; cp:character varying; id_pe_alumno:bigint; twitter:character varying; whatsapp:character varying; tel_movil:character varying; id_rh_empleado:bigint; procedencia:character varying; id_estado_procedencia:bigint; correo:character varying; nie:character varying; dui:character varying; nit:character varying.
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_estado_procedencia` (id_estado_procedencia) → public.estado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_municipio` (id_municipio) → public.municipio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_pe_alumno` (id_pe_alumno) → public.pe_alumno (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_alumno` (id)
- UNIQUE `uq_matricula` (matricula)
Índices: pk_id_alumno (id) UNIQUE; uq_matricula (matricula) UNIQUE.

#### public.periodo (S1 fila 2055)
Columnas: id:integer!; descripcion:character varying; abreviatura:character varying; trimestre:character varying; cuatrimestre:character varying.
- PRIMARY KEY `periodo_pkey` (id)
Índices: periodo_pkey (id) UNIQUE.

#### public.prd_conversion_detalle (S1 fila 2064)
Columnas: id:bigint; id_doc_compra_detalle:bigint; id_doc_venta_detalle:bigint.
- FOREIGN KEY `fk_id_doc_compra_detalle` (id_doc_compra_detalle) → public.doc_compra_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_detalle` (id_doc_venta_detalle) → public.doc_venta_detalle (id); DELETE NO ACTION, UPDATE NO ACTION

#### public.prd_lineas (S1 fila 2069)
Columnas: id:bigint! D; descripcion:character varying; id_inv_almacen:bigint!; costo:boolean D; color:character varying; predeterminado:boolean D; orden:character varying; id_prd_lineas:bigint.
- FOREIGN KEY `fk_id_inv_almacen` (id_inv_almacen) → public.inv_almacen (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_prd_lineas` (id_prd_lineas) → public.prd_lineas (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `prd_lineas_new_pkey` (id)
Índices: prd_lineas_descripcion_key (descripcion) UNIQUE; prd_lineas_new_pkey (id) UNIQUE.

#### public.producto_unidad_equivale_detalle (S1 fila 2102)
Columnas: id:bigint! D; id_producto_unidad_equivale:bigint!; descripcion:character varying; cantidad:numeric; id_producto_unidad:bigint!; cantidad_equivale:numeric; id_producto_unidad_equivalencia:bigint.
- FOREIGN KEY `fk_id_producto_unidad` (id_producto_unidad) → public.producto_unidad (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_producto_unidad_equivale` (id_producto_unidad_equivale) → public.producto_unidad_equivale (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_producto_unidad_equivalencia` (id_producto_unidad_equivalencia) → public.producto_unidad (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `producto_unidad_equivale_detalle_pkey` (id)
Índices: producto_unidad_equivale_detalle_pkey (id) UNIQUE.

#### public.ren_equipo (S1 fila 2190)
Columnas: id:bigint! D; descripcion:character varying; id_ren_clasificacion:bigint!; id_con_activo:bigint; id_inv_producto:bigint.
- FOREIGN KEY `fk_id_con_activo` (id_con_activo) → public.con_activo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_ren_clasificacion` (id_ren_clasificacion) → public.ren_clasificacion (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `ren_equipo_pkey` (id)
Índices: ren_equipo_pkey (id) UNIQUE.

#### public.rh_departamento (S1 fila 2245)
Columnas: id:bigint! D; descripcion:character varying(30)!; id_rh_departamento:bigint; soporte:boolean D; tolerancia_asistencia:integer D; tolerancia_entrada:integer D; tolerancia_permiso:integer D; tolerancia_retardo:boolean D; falta_retardo:integer D; tolerancia_falta:boolean D; confianza:boolean! D; id_nom_nomina_tipo:bigint; jornada_lunes_inicia:time without time zone; jornada_lunes_termina:time without time zone; jornada_martes_inicia:time without time zone; jornada_martes_termina:time without time zone; jornada_miercoles_inicia:time without time zone; jornada_miercoles_termina:time without time zone; jornada_jueves_inicia:time without time zone; jornada_jueves_termina:time without time zone; jornada_viernes_inicia:time without time zone; jornada_viernes_termina:time without time zone; jornada_sabado_inicia:time without time zone; jornada_sabado_termina:time without time zone; jornada_domingo_inicia:time without time zone; jornada_domingo_termina:time without time zone; id_con_accion:bigint; id_rpt_encabezado:bigint; codigo:character varying D; id_cc_catalogo:bigint; id_rh_departamento_gasto:bigint; colors:character varying; id_fin_agrupador:bigint; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint.
- FOREIGN KEY `fk_id_cc_catalogo` (id_cc_catalogo) → public.cc_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_accion` (id_con_accion) → public.con_accion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_nom_nomina_tipo` (id_nom_nomina_tipo) → public.nom_nomina_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_departamento_gasto` (id_rh_departamento_gasto) → public.rh_departamento_gasto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_departamento) → public.rh_departamento (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rpt_encabezado` (id_rpt_encabezado) → public.rpt_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_departamento_id_fin_agrupador_fkey` (id_fin_agrupador) → public.fin_agrupador (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_departamento_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_rh_departamento` (id)
Índices: pk_id_rh_departamento (id) UNIQUE.

#### public.rh_empleado (S1 fila 2251)
Columnas: id:bigint! D; nombre:character varying(100)!; paterno:character varying(100); materno:character varying(100); calle:character varying(150); colonia:character varying(150); num_int:character varying(10); num_ext:character varying(10); tel_dom:character varying(20); tel_movil:character varying(20); id_rh_departamento:bigint; id_rh_puesto:bigint; ingreso:character varying(50); correo:character varying(45); nss:character varying(25); rfc:character varying(25); curp:character varying(25); id_sexo:bigint; id_estado:bigint; id_entidad:bigint; umf:character varying(10); padre:character varying(50); madre:character varying(50); vendedor:boolean D; password:character varying(20); usuario:character varying(30); fecha_ingreso:date; fecha_nacimiento:date; id_con_catalogo:bigint; id_municipio:bigint; salario:numeric! D; huella:bytea; imagen:bytea; id_rh_estatus:bigint; id_cliente:bigint; smtp:character varying D; pop3:character varying D; correo_usuario:character varying D; correo_clave:character varying D; propina_fija:numeric D; cp:character varying; correo_puerto_pop3:integer D; correo_puerto_smtp:integer D; correo_direccion:character varying D; correo_nombre:character varying; id_rh_clasificacion:bigint; id_rh_grado:bigint; correo_tipo:integer D; autenticacion:boolean! D; id_cc_lista:bigint; ssl_pop:boolean D; ssl_smtp:boolean D; horario:boolean D; id_inv_producto:bigint; mo_porcentaje:numeric! D; firma:text; id_conf_empresa:bigint D; id_fin_banco_catalogo:bigint; sucursal:character varying; cuenta_banco:character varying; correo_personal:character varying; clabe:character varying; id_doc_cobro:bigint; minutos:integer D; id_proveedor:bigint; twitter:character varying; whatsapp:character varying; codigo:character varying; id_menu_idioma:bigint D; rfid:character varying D; capacidades:text D; tls:boolean D; tel_referencia1:character varying; tel_referencia2:character varying; observaciones:text; id_cliente_domicilio:bigint; id_rh_estado_civil:bigint; fondofijo:numeric D; creditoinfonavit:character varying D; sindicalizado:boolean D; id_conf_sucursal:bigint D; id_rh_puesto_riesgo:bigint; horas_dia:numeric D; dias_semana:numeric D; dias_periodo:numeric D; id_periodo_semana:bigint D; nacionalidad:character varying; id_con_catalogo_anticipo:bigint; id_rh_salario_cotiza:bigint; id_sat_usocfdi:bigint D; id_doc_venta_metodopago:bigint D; tarjeta_banco:character varying D; fonacot_cuenta:character varying D; con_saldo:numeric D; logistica:boolean D; esposa:character varying; id_hos_tipo_sangre:bigint; contacto1:character varying; contacto2:character varying; vacaciones_disfrutadas:numeric D; nomina_porcentaje:numeric D; imagen_firma:bytea; id_rh_perfiles_acceso:bigint; fonacot:character varying; afore:character varying; id_rpt_tablero_detalle:bigint; id_nom_prestacion:bigint; licencia:character varying; licencia_vence:date; id_rh_licencia_tipo:bigint; id_sat_regimenfiscal:bigint; correo_enviados:character varying D; id_rh_talla_calzado:bigint; id_rh_talla_cintura:bigint; id_rh_talla_largo:bigint; id_rh_talla_camisa:bigint; id_rh_talla_mano:bigint; id_rh_talla_faja:bigint; id_fin_agrupador:bigint; fecha_registro:timestamp without time zone D; id_rh_empleado_registro:bigint; embedding:vector(128); access_token:text; refresh_token:text; token_expiry:timestamp without time zone; maritimo:character varying; maritimo_vence:date; id_rh_maritimo_tipo:bigint; maritimo_emision:date; imagen_firma_autografa:bytea; tumbnail:bytea; id_rpt_tablero:bigint.
- CHECK `ck_mo` (mo_porcentaje); expresión no reproducida
- CHECK `ck_usuario` (usuario); expresión no reproducida
- CHECK `rh_empleado_nomina_porcentaje_check` (nomina_porcentaje); expresión no reproducida
- FOREIGN KEY `fk_conf_empresa` (id_conf_empresa) → public.conf_empresa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cc_lista` (id_cc_lista) → public.cc_lista (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente` (id_cliente) → public.cliente (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_cliente_domicilio` (id_cliente_domicilio) → public.cliente_domicilio (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo` (id_con_catalogo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_con_catalogo_anticipo` (id_con_catalogo_anticipo) → public.con_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_conf_sucursal` (id_conf_sucursal) → public.conf_sucursal (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_venta_metodopago` (id_doc_venta_metodopago) → public.doc_venta_metodopago (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_fin_banco_catalogo` (id_fin_banco_catalogo) → public.fin_banco_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_inv_producto` (id_inv_producto) → public.inv_producto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_menu_idioma` (id_menu_idioma) → public.menu_idioma (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_periodo_semana` (id_periodo_semana) → public.periodo_semana (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_proveedor` (id_proveedor) → public.proveedor (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_clasificacion` (id_rh_clasificacion) → public.rh_clasificacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_departamento` (id_rh_departamento) → public.rh_departamento (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_estado_civil` (id_rh_estado_civil) → public.rh_estado_civil (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_estatus` (id_rh_estatus) → public.rh_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_grado` (id_rh_grado) → public.rh_grado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_puesto` (id_rh_puesto) → public.rh_puesto (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_salario_cotiza` (id_rh_salario_cotiza) → public.rh_salario_cotiza (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_sat_usocfdi` (id_sat_usocfdi) → public.sat_usocfdi (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `pk_id_doc_cobro` (id_doc_cobro) → public.doc_cobro (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_fin_agrupador_fkey` (id_fin_agrupador) → public.fin_agrupador (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_nom_prestacion_fkey` (id_nom_prestacion) → public.nom_prestacion (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_rh_empleado_registro_fkey` (id_rh_empleado_registro) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_rh_licencia_tipo_fkey` (id_rh_licencia_tipo) → public.rh_licencia_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_rh_maritimo_tipo_fkey` (id_rh_maritimo_tipo) → public.rh_maritimo_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_rh_perfiles_acceso_fkey` (id_rh_perfiles_acceso) → public.rh_perfiles_acceso (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_rh_talla_calzado_fkey` (id_rh_talla_calzado) → public.rh_talla_calzado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_rh_talla_camisa_fkey` (id_rh_talla_camisa) → public.rh_talla_camisa (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_rh_talla_cintura_fkey` (id_rh_talla_cintura) → public.rh_talla_cintura (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_rh_talla_faja_fkey` (id_rh_talla_faja) → public.rh_talla_faja (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_rh_talla_largo_fkey` (id_rh_talla_largo) → public.rh_talla_largo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_rh_talla_mano_fkey` (id_rh_talla_mano) → public.rh_talla_mano (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_rpt_tablero_detalle_fkey` (id_rpt_tablero_detalle) → public.rpt_tablero_detalle (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_rpt_tablero_fkey` (id_rpt_tablero) → public.rpt_tablero (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_sat_regimenfiscal_fkey` (id_sat_regimenfiscal) → public.sat_regimenfiscal (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `rh_empleado_id_sat_regimenfiscal_fkey1` (id_sat_regimenfiscal) → public.sat_regimenfiscal (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `uq_id` (id)
- UNIQUE `uq_usuario` (usuario)
Índices: fki_id_rh_grado (id_rh_grado); uq_id (id) UNIQUE; uq_usuario (usuario) UNIQUE.

#### public.rh_empleado_doc_estatus (S1 fila 2289)
Columnas: id_rh_empleado:bigint!; id_doc_estatus:bigint!; id_doc_tipo:bigint!.
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION

#### public.rh_empleado_doc_estatus_visible (S1 fila 2292)
Columnas: id:bigint! D; id_rh_empleado:bigint!; id_doc_estatus:bigint!; id_doc_tipo:bigint!.
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `rh_empleado_doc_estatus_visible_pkey` (id)
Índices: rh_empleado_doc_estatus_visible_pkey (id) UNIQUE.

#### public.rh_empleado_inv_catalogo (S1 fila 2331)
Columnas: id:bigint! D; id_rh_empleado:bigint; id_inv_catalogo:bigint.
- FOREIGN KEY `fk_id_inv_catalogo` (id_inv_catalogo) → public.inv_catalogo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `rh_empleado_inv_catalogo_pkey` (id)
- UNIQUE `uk_rh_empleado_inv_catalogo` (id_rh_empleado, id_inv_catalogo)
Índices: rh_empleado_inv_catalogo_pkey (id) UNIQUE; uk_rh_empleado_inv_catalogo (id_rh_empleado, id_inv_catalogo) UNIQUE.

#### public.rh_empleado_org_mensaje (S1 fila 2348)
Columnas: id:bigint! D; id_rh_empleado:bigint!; id_doc_tipo:bigint!; id_doc_estatus:bigint!; correo:boolean D; importe_maximo:numeric D; descuento_maximo:numeric D; mensaje:boolean D; importe_minimo:numeric D; funcion:text.
- FOREIGN KEY `fk_id_doc_estatus` (id_doc_estatus) → public.doc_estatus (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_doc_tipo` (id_doc_tipo) → public.doc_tipo (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `rh_empleado_org_mensaje_pkey` (id)
Índices: rh_empleado_org_mensaje_pkey (id) UNIQUE.

#### public.rh_empleado_privilegio (S1 fila 2356)
Columnas: id_rh_empleado:bigint!; id_rh_privilegio:bigint!; permitido:boolean! D; id:bigint! D.
- FOREIGN KEY `fk_id_rh_empleado` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rh_privilegio` (id_rh_privilegio) → public.rh_privilegio (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `rh_empleado_privilegio_pkey` (id)
Índices: rh_empleado_privilegio_pkey (id) UNIQUE.

#### public.rpt_encabezado (S1 fila 2514)
Columnas: id:bigint!; descripcion:character varying; archivoxml:bytea; id_rpt_modulo:bigint; id_padre:bigint; id_rpt_masivo_consulta:bigint; final:boolean D; archivo:bytea; nombre:character varying; ruta:character varying; cr:boolean D; informacion:text.
- FOREIGN KEY `fk_id_padre` (id_padre) → public.rpt_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rpt_masivo_consulta` (id_rpt_masivo_consulta) → public.rpt_masivo_consulta (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `fk_id_rpt_modulo` (id_rpt_modulo) → public.rpt_modulo (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `pk_id_rpt_encabezado` (id)
- UNIQUE `uq_rpt_descripcion` (descripcion)
Índices: pk_id_rpt_encabezado (id) UNIQUE; uq_rpt_descripcion (descripcion) UNIQUE.

#### public.sat_claveprodserv (S1 fila 2573)
Columnas: id:bigint!; descripcion:character varying; codigo:character varying; activo:boolean D.
- PRIMARY KEY `sat_claveprodserv_pkey` (id)
Índices: sat_claveprodserv_pkey (id) UNIQUE.

#### public.sat_tipo_relacion (S1 fila 2639)
Columnas: id:bigint!; descripcion:character varying; codigo:character varying; activo:boolean D.
- PRIMARY KEY `sat_tipo_relacion_pkey` (id)
Índices: sat_tipo_relacion_pkey (id) UNIQUE.

#### public.tal_equipo (S1 fila 2723)
Columnas: id:bigint! D; descripcion:character varying; serie:character varying; codigo:character varying; marca:character varying; modelo:character varying; numero:character varying; alcance:character varying; resolucion:character varying; id_tal_equipo_clasifica:bigint!; id_rh_empleado:bigint.
- FOREIGN KEY `fk_id_tal_equipo_clasifica` (id_tal_equipo_clasifica) → public.tal_equipo_clasifica (id); DELETE NO ACTION, UPDATE NO ACTION
- FOREIGN KEY `tal_equipo_id_rh_empleado_fkey` (id_rh_empleado) → public.rh_empleado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `tal_equipo_pkey` (id)
Índices: idx_tal_equipo_clasifica (id_tal_equipo_clasifica); tal_equipo_pkey (id) UNIQUE.

#### public.tal_equipo_clasifica (S1 fila 2727)
Columnas: id:bigint! D; descripcion:character varying; estilo:text; mensaje:character varying; id_rpt_encabezado:bigint!; funcion:text D; folio:bigint!; activo:boolean D.
- FOREIGN KEY `fk_id_rpt_encabezado` (id_rpt_encabezado) → public.rpt_encabezado (id); DELETE NO ACTION, UPDATE NO ACTION
- PRIMARY KEY `tal_equipo_clasifica_pkey` (id)
Índices: tal_equipo_clasifica_pkey (id) UNIQUE.

## 8. Fichas por firma — perfil de código y dependencias
Cada ficha incluye huella y referencias concretas al cuerpo. Las operaciones/condiciones detectadas son indicios léxicos (pueden omitir ramas, falsos positivos, sobrecargas y SQL dinámico); ver sección 4 para reglas revisadas manualmente. Incluso sin escritura detectada, NO ejecutar sin verificación. Los nombres no calificados requieren resolver search_path y tipos de argumentos.

### `inventario.set_producto_disminuye(_id_empleado bigint, p_id_inv_producto bigint, p_id_inv_almacen bigint, p_cantidad numeric, p_descripcion character varying, p_control boolean, p_id_doc_venta_detalle bigint, p_id_doc_venta_estatus bigint, p_pedido boolean, p_backorder boolean, p_produccion boolean)`
- Fuente S4 fila 3; MD5 `fd8c34ae1b9ba1b9b5c6047bf1895ca6`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.5; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.doc_venta_detalle_propiedad, public.inv_stock, public.inv_stock_auxiliar.
- Escrituras directas detectadas: INSERT INTO public.inv_stock_auxiliar.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if p_cantidad > v_existencia then`; `if p_control then`; `if not p_control then`; `return p_id_inv_producto;`.

### `inventario.set_producto_disminuye(_id_empleado bigint, p_id_inv_producto bigint, p_id_inv_almacen bigint, p_id_inv_ubicacion bigint, p_cantidad numeric, p_descripcion character varying, p_control boolean, p_id_doc_venta_detalle bigint, p_id_doc_venta_estatus bigint)`
- Fuente S4 fila 4; MD5 `aa2d4f6d1457584d35f3e785dc170e0f`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.5; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.doc_venta_detalle_propiedad, public.inv_stock, public.inv_stock_auxiliar.
- Escrituras directas detectadas: INSERT INTO public.inv_stock_auxiliar.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if p_cantidad > v_existencia then`; `if p_control then`; `if not p_control then`; `return p_id_inv_producto;`.

### `inventario.set_venta_disminuye(p_id_usuario bigint, p_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 3; MD5 `dc6a4350f0c990dd48bab040bf1d183b`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.5; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.doc_estatus_tipo, public.doc_venta_detalle, public.doc_venta_detalle_propiedad, public.doc_venta_encabezado, public.doc_venta_estatus, public.inv_ingrediente_detalle, public.inv_ingrediente_encabezado, public.inv_producto, public.inv_stock, public.inv_stock_auxiliar, public.producto_unidad_equivale_detalle.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: inventario.set_producto_disminuye; sum [esquema/firma por resolver].
- Alertas: excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (`; `if documento.id_inv_almacen_sale is null then`; `if (registro.control) then`; `return false;`; `if validacion.conteo = 0 then`; `if (componente.control) then`; `return p_id_doc_venta_encabezado;`.

### `membresias.doc_venta_inserta(_id_clb_membresia bigint, _ids character varying)`
- Fuente S3 fila 4; MD5 `16cc1bd6b2fd4cf858bcab78e49b44c3`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.clb_membresia, public.clb_membresia_adeudo, public.cliente_domicilio, public.doc_venta_detalle, public.inv_producto_codigo.
- Escrituras directas detectadas: UPDATE public.doc_venta_detalle.
- Dependencias candidatas: array_a_registro [esquema/firma por resolver]; sp_doc_venta_detalle_insert [esquema/firma por resolver]; sp_doc_venta_encabezado_insert [esquema/firma por resolver]; stp_clb_membresia_adeudo_descripcion [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(numero, -1);`.

### `public._exec_formula(_formula character varying, _parametros character varying[])`
- Fuente S4 fila 5; MD5 `ad2e324d94ded0b23d3ad947cfe93b85`; retorno `character varying`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: SQL dinámico o EXECUTE.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (_formula ilike '') then`; `return _respuesta;`.

### `public._fn_color_contraste(_color character varying)`
- Fuente S4 fila 6; MD5 `29a959aa634027f38c9bef73dc4d56d2`; retorno `character varying`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return case when respuesta > 125 then '' else '' end;`.

### `public._sp_doc_procesa(_id_doc_compra_encabezado bigint, _id_doc_venta_encabezado bigint, _id_doc_estatus bigint, _fecha date, _posible_folio bigint)`
- Fuente S4 fila 7; MD5 `6367a165514189db10acd02319df91e8`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return -100;`.

### `public._sp_doc_venta_impuesto(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 5; MD5 `ea2f0670f7592d8d622c0efeee6b5cd9`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_impuesto, public.doc_venta_detalle, public.doc_venta_detalle_impuesto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _impuesto is null then`; `return 0;`; `return _impuesto;`.

### `public._sp_doc_venta_total(_id bigint)`
- Fuente S3 fila 6; MD5 `097730642db399f37fb6991d20d9fb4b`; retorno `numeric[]`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_select [esquema/firma por resolver]; sp_doc_venta_encabezado_select_subtotal [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(_respuesta, array[0,0,0]);`.

### `public._tr_doc_venta_detalle_componente_inserta()`
- Fuente S3 fila 7; MD5 `7e26ee8e115d59bbb915a5d4e5df795f`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.inv_producto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if coalesce(producto.costo, -1) <= 0 then`; `new.id_fin_moneda = registro.id_fin_moneda;`; `new.tc = registro.tc;`; `new.costo = producto.costo;`; `return new;`.

### `public._tr_doc_venta_detalle_concepto()`
- Fuente S3 fila 8; MD5 `812332948289ee382dc9e07eb3236532`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle.
- Escrituras directas detectadas: UPDATE public.doc_venta_detalle.
- Dependencias candidatas: sp_doc_venta_detalle_ajusta [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo; trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if tg_op = '' then`; `perform (select sp_doc_venta_detalle_ajusta(new.id_doc_venta_detalle));`; `return new;`.

### `public._tr_doc_venta_detalle_concepto_elimina()`
- Fuente S3 fila 9; MD5 `d8c89feeff112a6ffa703ee7337d7840`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle.
- Escrituras directas detectadas: UPDATE public.doc_venta_detalle.
- Dependencias candidatas: sp_doc_venta_detalle_ajusta [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo; trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `perform (select sp_doc_venta_detalle_ajusta(old.id_doc_venta_detalle));`; `return new;`.

### `public._tr_doc_venta_detalle_delete()`
- Fuente S3 fila 10; MD5 `15ed7ef323d378a796d82d9932539800`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente_concepto, public.doc_venta_detalle, public.doc_venta_encabezado, public.inv_producto_codigo.
- Escrituras directas detectadas: UPDATE public.doc_venta_detalle.
- Dependencias candidatas: sp_doc_venta_detalle_ajusta [esquema/firma por resolver]; sp_doc_venta_detalle_insert [esquema/firma por resolver]; stp_hos_estado_cuenta_calculo [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo; trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if registro.id < 0 and registro.aceptado = false then`; `if registro.id > 0 then`; `perform (sp_doc_venta_detalle_ajusta(registro.id));`; `return old;`.

### `public._tr_doc_venta_detalle_elimina_after()`
- Fuente S3 fila 11; MD5 `a91faf67896c911a49e94647995f5524`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_detalle_prorratea [esquema/firma por resolver].
- Alertas: trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return old;`.

### `public._tr_doc_venta_detalle_extra()`
- Fuente S3 fila 12; MD5 `238093e32e4e8f84ea12583d8237ca0c`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `new.descuento_general := (new.cantidad * new.precio) * (new.descuento / 100);`; `new.importe := (new.cantidad * new.precio) - new.descuento_general;`; `return new;`.

### `public._tr_doc_venta_detalle_insert()`
- Fuente S3 fila 13; MD5 `c677195e5511e103f1811c6c1dfcc0f4`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.6; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.inv_impuesto_venta, public.inv_producto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (registro.conteo) <= 0 then`; `return new;`.

### `public._tr_doc_venta_detalle_inserta_antes()`
- Fuente S3 fila 14; MD5 `3df48238497f76437ccee8a55f315f1f`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.inv_ingrediente_detalle, public.inv_ingrediente_encabezado, public.inv_producto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `new.costo = coalesce(`; `return new;`.

### `public._tr_doc_venta_detalle_update()`
- Fuente S3 fila 15; MD5 `bdbabc28dca7b9d0cde24a1c5b2d3288`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_insert [esquema/firma por resolver].
- Alertas: trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if old.liberado != new.liberado then`; `perform (select sp_doc_venta_detalle_impuesto_insert(new.id));`; `return new;`.

### `public._tr_doc_venta_encabezado()`
- Fuente S3 fila 16; MD5 `20877ab788fe00faa799498464fbd5df`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.4; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.cfg_documento, public.cliente, public.doc_tipo, public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: array_a_registro [esquema/firma por resolver]; sp_doc_venta_encabezado_saldo [esquema/firma por resolver]; sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sum [esquema/firma por resolver].
- IDs cfg_documento candidatos: 320.
- Alertas: trigger/NEW/OLD; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (select modificable from doc_tipo where id = new.id_doc_tipo) then`; `return new;`; `if new.id_doc_estatus in(3,5) then`; `if clientelimitecredito > 0 and clientelimitecredito < (documentoactual + saldoactual) then`.

### `public._tr_doc_venta_encabezado_extra_relacion_inserta()`
- Fuente S3 fila 17; MD5 `6ae236cc56994d7f63eac8cfb4b06664`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.6; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.doc_tipo, public.doc_venta_encabezado, public.doc_venta_encabezado_sat.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (select uuid from doc_venta_encabezado_sat where id_doc_venta_encabezado = new.id_doc_venta_encabezado) is null then`; `return false;`; `return new;`.

### `public._tr_doc_venta_encabezado_recalcula_tc()`
- Fuente S3 fila 18; MD5 `0b21af1a8e46205bad6cf89918f838d7`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_tipo, public.doc_venta_detalle, public.doc_venta_detalle_concepto, public.doc_venta_encabezado.
- Escrituras directas detectadas: UPDATE public.doc_venta_detalle.
- Dependencias candidatas: sp_doc_venta_detalle_ajusta [esquema/firma por resolver]; sp_precio_cliente [esquema/firma por resolver]; sp_precio_tipo_cambio [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo; trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if new.id_doc_tipo in((select id from doc_tipo where modificable)) then`; `return new;`.

### `public._tr_doc_venta_encabezado_update()`
- Fuente S3 fila 19; MD5 `29f371dc006cefc2efcccb171c7dd943`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.6; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.cliente, public.cliente_concepto, public.doc_venta_detalle, public.doc_venta_encabezado.
- Escrituras directas detectadas: UPDATE public.doc_venta_detalle.
- Dependencias candidatas: sp_doc_venta_detalle_ajusta [esquema/firma por resolver]; sp_doc_venta_detalle_delete [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo; trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `perform (sp_doc_venta_detalle_ajusta(registro.id));`; `if new.id_doc_tipo = 1047 and old.id_cliente <> new.id_cliente then`; `perform (sp_doc_venta_detalle_delete(registro.id));`; `return new;`.

### `public._tr_doc_venta_estatus_inserta()`
- Fuente S3 fila 20; MD5 `39da9f2b69ee4113bf6ef66f1aa48b54`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.4; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.cfg_documento, public.cliente, public.con_gasto_estatus, public.doc_compra_encabezado, public.doc_compra_estatus, public.doc_estatus, public.doc_estatus_tipo, public.doc_impuesto, public.doc_relacion, public.doc_tipo, public.doc_venta_comision, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.doc_venta_estatus, public.fin_movimiento_estatus, public.fin_venta_auxiliar, public.inv_ingrediente_detalle, public.inv_ingrediente_encabezado, public.inv_producto, public.org_mensaje, public.rh_empleado, public.rh_empleado_org_mensaje, public.sat_claveprodserv.
- Escrituras directas detectadas: INSERT INTO public.con_gasto_estatus; INSERT INTO public.doc_compra_estatus; INSERT INTO public.doc_venta_comision; INSERT INTO public.doc_venta_estatus; INSERT INTO public.fin_movimiento_estatus; INSERT INTO public.fin_venta_auxiliar; INSERT INTO public.org_mensaje; UPDATE public.doc_tipo; UPDATE public.doc_venta_detalle; UPDATE public.doc_venta_encabezado; UPDATE public.doc_venta_estatus.
- Dependencias candidatas: array_a_registro [esquema/firma por resolver]; fi_co_poliza_venta [esquema/firma por resolver]; sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sp_precio_cliente [esquema/firma por resolver]; sum [esquema/firma por resolver].
- IDs cfg_documento candidatos: 320, 333.
- Alertas: DML/DDL sobre objetos de catálogo; trigger/NEW/OLD; SQL dinámico o EXECUTE; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (documento.tc_general = 0) then`; `return false;`; `if documento.validacion and length(documento.rfc) = 12 then`; `if mensaje <> '' then`; `if (`; `if (select case when valor = 1 then true else false end from cfg_documento where id = 333) and new.id_doc_estatus in(5) then`; `if _folionuevo is not null then`; `if documento.folio is null then`.

### `public._tr_doc_venta_folio()`
- Fuente S3 fila 21; MD5 `8f4030fd84d3ec16834f8fa36ec86947`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.4; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _id is not null then`; `if new.id <> _id then`; `return false;`; `return new;`.

### `public._tr_doc_venta_sat_folio()`
- Fuente S3 fila 22; MD5 `769a6dc81192ca14c17dc91d65567662`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.6; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.doc_venta_encabezado_sat.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _contador > 0 then`; `return new;`.

### `public._tr_fin_movimiento_venta_referencia()`
- Fuente S3 fila 23; MD5 `63c4cb307c1cb60ab9359b39bfce6465`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.3; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.fin_movimiento_encabezado, public.fin_movimiento_venta_referencia, public.fin_venta_auxiliar.
- Escrituras directas detectadas: DELETE FROM public.fin_venta_auxiliar; INSERT INTO public.fin_venta_auxiliar; UPDATE public.fin_venta_auxiliar.
- Dependencias candidatas: sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo; trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if tg_op = '' then`; `return new;`; `elseif tg_op = '' then`; `return old;`.

### `public.array_a_registro(character varying[])`
- Fuente S4 fila 8; MD5 `5092758d26e7732dd208a11805b756cd`; retorno `SETOF character varying`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return next in_array[i];`.

### `public.array_to_row(anyarray)`
- Fuente S4 fila 9; MD5 `5b2dcce7393abea71c6eee6e0c28da78`; retorno `SETOF anyelement`; lenguaje sql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `public.cantidadconletra_moneda(numero numeric, id_fin_moneda bigint)`
- Fuente S4 fila 10; MD5 `e67dc5a32db4a217f2a7f82b2622795e`; retorno `character varying`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.fin_moneda.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if total=0 then`; `return '';`; `if total > 1999999 then`; `if total > 999999 then`; `if total > 999 then`; `if sav = 0 then`; `if centi = 0 then`; `if centi = 1 then`.

### `public.co_poliza_venta(_id_doc_encabezado bigint, _id_rh_empleado bigint)`
- Fuente S3 fila 24; MD5 `dca7afea6d9174a62904a801b91ed589`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.4; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.cc_lista, public.cc_lista_distribucion, public.cliente, public.con_accion, public.con_accion_detalle, public.con_catalogo, public.con_periodo, public.con_periodo_cierre, public.con_poliza_detalle, public.con_poliza_tipo, public.consecutivos, public.doc_cobro, public.doc_corte, public.doc_impuesto, public.doc_tipo, public.doc_tipo_contabiliza, public.doc_venta_detalle, public.doc_venta_detalle_extra, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.fin_movimiento_encabezado, public.fin_movimiento_venta_referencia, public.inv_catalogo, public.inv_costo_venta, public.inv_producto, public.inv_producto_catalogo.
- Escrituras directas detectadas: DELETE FROM public.con_poliza_detalle; INSERT INTO public.con_poliza_detalle; UPDATE public.consecutivos; UPDATE public.doc_venta_encabezado.
- Dependencias candidatas: sp_con_poliza_aplica [esquema/firma por resolver]; sp_con_poliza_desaplica [esquema/firma por resolver]; sp_doc_venta_encabezado_total_extras [esquema/firma por resolver]; sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sp_doc_venta_total_moneda [esquema/firma por resolver]; sp_poliza_insert_detalle [esquema/firma por resolver]; sp_poliza_insert_encabezado [esquema/firma por resolver]; sp_valida_fecha [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _id_con_poliza_encabezado is null and _id_doc_estatus_documento = 3 then`; `return -3;`; `elseif _id_con_poliza_encabezado is null and _id_doc_estatus_documento not in(3) then`; `elseif _id_con_poliza_encabezado > 0 and _id_doc_estatus_documento = 3 then`; `if sp_valida_fecha(_fecha) then`; `perform (select sp_con_poliza_aplica(_id_con_poliza_cancelacion));`; `return _id_con_poliza_cancelacion;`; `if _detalle.cargo <> 0 or _detalle.abono <> 0 then`.

### `public.doc_venta_auxiliar_inserta(numerodetalle bigint)`
- Fuente S3 fila 25; MD5 `b044f132a196d83f92467ca762a3f6e9`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_estatus_tipo, public.doc_venta_auxiliar, public.doc_venta_detalle, public.doc_venta_detalle_componente, public.doc_venta_encabezado, public.doc_venta_estatus, public.inv_producto, public.inv_stock_auxiliar.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_auxiliar.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if vregistro.id_inv_producto_tipo = 1 then`; `if vregistro.id_inv_producto_tipo = 4 then`; `if vregistro.cantidad > vexistencia then`; `return false;`; `return 1;`.

### `public.doc_venta_auxiliar_inserta(numerodetalle bigint, ids bigint[])`
- Fuente S3 fila 26; MD5 `243c3c16c64f5d063b079ad45e00f6a7`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_compra_auxiliar, public.doc_venta_detalle, public.inv_producto, public.inv_stock_auxiliar.
- Escrituras directas detectadas: INSERT INTO public.doc_compra_auxiliar.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return 1;`.

### `public.doc_venta_encabezado_saldo(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 27; MD5 `1d0d26b6b21b0ca05257003215138fd4`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.3; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.fin_movimiento_encabezado, public.fin_movimiento_venta_referencia.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(saldo, 0.00);`.

### `public.doc_venta_encabezado_saldo(_id_doc_venta_encabezado bigint, _fecha date)`
- Fuente S3 fila 28; MD5 `86d546130833fab3f5aef84bf04d62b6`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.3; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.fin_movimiento_encabezado, public.fin_movimiento_venta_referencia.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(saldo, 0.00);`.

### `public.doc_venta_encabezado_saldo(_id_doc_venta_encabezado bigint, _fecha date, _id_fin_movimiento_encabezado bigint)`
- Fuente S3 fila 29; MD5 `43e1607898b13606f8eb550940ee8a24`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.3; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.fin_movimiento_encabezado, public.fin_movimiento_venta_referencia.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(saldo, 0.00);`.

### `public.fi_co_poliza_venta(_id_rh_empleado bigint, _id_doc_encabezado bigint, _id_doc_estatus bigint)`
- Fuente S3 fila 30; MD5 `fe287d1d7b648109451226f7bffb9d1b`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cc_catalogo, public.cc_lista, public.cc_lista_distribucion, public.cfg_documento, public.cliente, public.con_accion, public.con_accion_detalle, public.con_catalogo, public.con_catalogo_inv_catalogo, public.con_catalogo_inv_producto, public.con_poliza_detalle, public.con_poliza_encabezado, public.con_poliza_tipo, public.consecutivos, public.doc_cobro, public.doc_corte, public.doc_estatus_tipo, public.doc_impuesto, public.doc_tipo, public.doc_venta_detalle, public.doc_venta_detalle_extra, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.doc_venta_estatus, public.fin_movimiento_encabezado, public.fin_movimiento_venta_referencia, public.inv_catalogo, public.inv_producto, public.inv_producto_catalogo.
- Escrituras directas detectadas: DELETE FROM public.con_poliza_detalle; INSERT INTO public.con_poliza_detalle; UPDATE public.con_poliza_detalle; UPDATE public.con_poliza_encabezado; UPDATE public.consecutivos; UPDATE public.doc_venta_encabezado; UPDATE public.doc_venta_estatus.
- Dependencias candidatas: sp_con_poliza_aplica [esquema/firma por resolver]; sp_con_poliza_desaplica [esquema/firma por resolver]; sp_doc_venta_encabezado_select_subtotal [esquema/firma por resolver]; sp_doc_venta_encabezado_total_extras [esquema/firma por resolver]; sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sp_doc_venta_total_moneda [esquema/firma por resolver]; sp_poliza_insert_detalle [esquema/firma por resolver]; sp_poliza_insert_encabezado [esquema/firma por resolver]; sum [esquema/firma por resolver].
- IDs cfg_documento candidatos: 289.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if coalesce(documento.id_con_accion, -1) < 0 then`; `return -1;`; `if estatus.para_cancelar is null and _id_doc_estatus = 3 then`; `return -3;`; `elseif estatus.para_generar is null and _id_doc_estatus not in(3) then`; `elseif estatus.para_cancelar is not null and estatus.para_generar is null and _id_doc_estatus = 3 then`; `perform (select sp_con_poliza_aplica(polizacancelacion));`; `return polizacancelacion;`.

### `public.json_doc_venta_total_openpay(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 31; MD5 `243e1e3af92ea08fda1e64cfac5a5409`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_total_select [esquema/firma por resolver].
- IDs cfg_documento candidatos: 385.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return respuesta;`.

### `public.json_doc_venta_tpv_adeudo()`
- Fuente S3 fila 32; MD5 `9b00580b5eba188f5bb650a55e01daf2`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_estatus, public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_total_select [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return respuesta;`.

### `public.json_doc_venta_tpv_adeudo(_id_cliente bigint)`
- Fuente S3 fila 33; MD5 `861ccbdee0b7d43732beb637cd36dbdc`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_estatus, public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_total_select [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return respuesta;`.

### `public.json_doc_venta_tpv_adeudo(_id_cliente bigint, _fecha date)`
- Fuente S3 fila 34; MD5 `de2252b39141e91c67c7aaf971141450`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_estatus, public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_total_select [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return json_build_object(`.

### `public.json_doc_venta_tpv_paynet(numero bigint)`
- Fuente S3 fila 35; MD5 `3355ada1d5f330118da3263273f1e0a4`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.doc_venta_encabezado, public.fin_moneda.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_total_select [esquema/firma por resolver].
- IDs cfg_documento candidatos: 380, 382, 384, 385.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return respuesta;`.

### `public.json_doc_venta_tpv_recibo(numero bigint)`
- Fuente S3 fila 36; MD5 `35f3cf63ada411f0b9052de272ab43bc`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_tpv.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return respuesta;`.

### `public.json_doc_venta_tpv_tarjeta(numero bigint)`
- Fuente S3 fila 37; MD5 `f43f7386203dc0b54cb9c647dfd793e1`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.doc_venta_encabezado, public.fin_moneda.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_total_select [esquema/firma por resolver].
- IDs cfg_documento candidatos: 380, 382, 384, 385.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return respuesta;`.

### `public.sp_con_cancela_venta(bigint, date, bigint)`
- Fuente S3 fila 38; MD5 `d66f5bfd22e6fb55b87919cca9cd5436`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.con_catalogo, public.con_poliza_detalle, public.con_poliza_encabezado, public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_con_poliza_aplica [esquema/firma por resolver]; sp_poliza_insert_detalle [esquema/firma por resolver]; sp_poliza_insert_encabezado [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `perform sp_poliza_insert_detalle(`; `perform (select sp_con_poliza_aplica(_id_con_poliza_encabezado) );`; `return _id_con_poliza_encabezado;`.

### `public.sp_con_poliza_accion_venta(_id_doc_encabezado bigint, _id_rh_empleado bigint, _id_doc_estatus bigint)`
- Fuente S4 fila 11; MD5 `7ec68cc9359291087f4d2a52a80d6fd4`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cc_lista, public.cc_lista_distribucion, public.cliente, public.con_accion, public.con_accion_detalle, public.con_catalogo, public.con_poliza_tipo, public.doc_cobro, public.doc_corte, public.doc_impuesto, public.doc_tipo, public.doc_tipo_contabiliza, public.doc_venta_detalle, public.doc_venta_detalle_extra, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.fin_movimiento_encabezado, public.fin_movimiento_venta_referencia, public.inv_catalogo, public.inv_costo_venta, public.inv_producto, public.inv_producto_catalogo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_con_poliza_aplica [esquema/firma por resolver]; sp_doc_venta_encabezado_total_extras [esquema/firma por resolver]; sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sp_doc_venta_total_moneda [esquema/firma por resolver]; sp_poliza_insert_detalle [esquema/firma por resolver]; sp_poliza_insert_encabezado [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _detalle.cargo <> 0 or _detalle.abono <> 0 then`; `perform (select sp_poliza_insert_detalle(`; `perform (select sp_con_poliza_aplica(_id_con_poliza_encabezado));`; `return _id_con_poliza_encabezado;`.

### `public.sp_con_poliza_accion_venta(bigint, bigint)`
- Fuente S4 fila 12; MD5 `3ea4aa81c152b9bc450aae5e48e6adb1`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cc_lista, public.cc_lista_distribucion, public.cliente, public.con_accion, public.con_accion_detalle, public.con_catalogo, public.con_poliza_tipo, public.doc_cobro, public.doc_corte, public.doc_impuesto, public.doc_tipo, public.doc_tipo_contabiliza, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.fin_movimiento_encabezado, public.fin_movimiento_venta_referencia, public.inv_catalogo, public.inv_costo_venta, public.inv_producto, public.inv_producto_catalogo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_con_poliza_aplica [esquema/firma por resolver]; sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sp_doc_venta_total_moneda [esquema/firma por resolver]; sp_poliza_insert_detalle [esquema/firma por resolver]; sp_poliza_insert_encabezado [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `perform (select sp_poliza_insert_detalle(`; `perform (select sp_con_poliza_aplica(_id_con_poliza_encabezado));`; `return _id_con_poliza_encabezado;`.

### `public.sp_con_poliza_aplica(_id_encabezado bigint)`
- Fuente S4 fila 13; MD5 `d14897547e2fb96cfd50f7528a90eadb`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.4; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.cc_catalogo, public.con_catalogo, public.con_periodo, public.con_periodo_cierre, public.con_poliza_detalle, public.con_poliza_encabezado, public.con_saldo.
- Escrituras directas detectadas: UPDATE public.con_poliza_encabezado.
- Dependencias candidatas: sp_con_saldo_insert [esquema/firma por resolver]; sp_con_saldo_movimientos [esquema/firma por resolver]; sp_con_saldo_saldo_inicial [esquema/firma por resolver]; sp_valida_poliza [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (select id_con_periodo_estatus from con_periodo_cierre where id_con_periodo = _id_con_periodo and id_periodo = _id_periodo) = 2 then`; `return -1;`; `perform (`; `perform (select sp_con_saldo_movimientos(_registro.id_con_catalogo, _id_con_periodo, _id_periodo, _registro.cargo, _registro.abono, _registro.id_cc_catalogo));`; `perform (select sp_con_saldo_saldo_inicial(_registro.id_con_catalogo, _registro.cargo, _registro.abono, _id_periodo, _id_con_periodo, _registro.id_cc_catalogo));`; `return _id_encabezado;`.

### `public.sp_con_poliza_aplica(bigint, integer)`
- Fuente S4 fila 14; MD5 `4663d19f9630fb86932e8efd37cb4bfa`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.4; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.con_poliza_detalle, public.con_poliza_encabezado, public.con_saldo.
- Escrituras directas detectadas: UPDATE public.con_poliza_encabezado.
- Dependencias candidatas: sp_con_saldo_insert [esquema/firma por resolver]; sp_con_saldo_movimientos [esquema/firma por resolver]; sp_con_saldo_saldo_inicial [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `perform (`; `return _id_encabezado;`.

### `public.sp_con_poliza_desaplica(_id_con_poliza_encabezado bigint)`
- Fuente S4 fila 15; MD5 `9b6bff87dac3e8933704c708de17040f`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.4; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.cc_lista, public.cc_lista_distribucion, public.con_catalogo, public.con_periodo, public.con_periodo_cierre, public.con_poliza_detalle, public.con_poliza_encabezado, public.con_saldo.
- Escrituras directas detectadas: UPDATE public.con_poliza_encabezado.
- Dependencias candidatas: sp_con_saldo_insert [esquema/firma por resolver]; sp_con_saldo_movimientos [esquema/firma por resolver]; sp_con_saldo_saldo_inicial [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (select con_periodo_cierre.id_con_periodo_estatus`; `return false;`; `perform (`; `return _id_con_poliza_encabezado;`.

### `public.sp_contabiliza_cobro(_referencia character varying, _fecha date, _descripcion_doc_cobro character varying, _importe numeric)`
- Fuente S4 fila 16; MD5 `b8af9e6cb5cf0df7898c51760d4ebd4f`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.con_accion, public.con_accion_detalle, public.con_catalogo, public.con_poliza_tipo, public.doc_cobro.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_poliza_insert_detalle [esquema/firma por resolver]; sp_poliza_insert_encabezado [esquema/firma por resolver].
- IDs cfg_documento candidatos: 17.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `perform (select sp_poliza_insert_detalle(`; `return _id_doc_poliza_encabezado;`.

### `public.sp_doc_compra_descuento_insert(_id_doc_compra_encabezado bigint, _descuento numeric)`
- Fuente S4 fila 17; MD5 `7da77315afda1bdd227d0cc5cf63ea29`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_compra_detalle, public.doc_compra_detalle_impuesto, public.doc_compra_encabezado.
- Escrituras directas detectadas: UPDATE public.doc_compra_detalle; UPDATE public.doc_compra_detalle_impuesto; UPDATE public.doc_compra_encabezado.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _id_doc_compra_encabezado;`.

### `public.sp_doc_compra_detalle_insert(_id_doc_compra_encabezado bigint, _codigo_inv_producto character varying, _cantidad numeric, _descuento numeric, _precio numeric, _entrega date, _descripcion character varying)`
- Fuente S4 fila 18; MD5 `9cc76d541c1810f4120a4f6de3252b2c`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.con_catalogo_inv_producto, public.consecutivos, public.doc_compra_detalle, public.inv_producto, public.inv_producto_codigo.
- Escrituras directas detectadas: INSERT INTO public.doc_compra_detalle; UPDATE public.consecutivos.
- Dependencias candidatas: sp_doc_compra_detalle_impuesto_insert [esquema/firma por resolver].
- IDs cfg_documento candidatos: 18.
- Alertas: DML/DDL sobre objetos de catálogo; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if found then`; `perform (select sp_doc_compra_detalle_impuesto_insert(_id));`; `return _id;`.

### `public.sp_doc_compra_detalle_insert(bigint, bigint, double precision, double precision, double precision)`
- Fuente S4 fila 19; MD5 `fcb95a5eaa87e9ab6ea32c18d46995b7`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_compra_detalle, public.inv_producto_codigo.
- Escrituras directas detectadas: INSERT INTO public.doc_compra_detalle; UPDATE public.consecutivos.
- Dependencias candidatas: sp_doc_compra_detalle_impuesto_insert [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if found then`; `perform (select sp_doc_compra_detalle_impuesto_insert(_id));`; `return _id;`.

### `public.sp_doc_venta_agrupa(_id_doc_tipo bigint, _id_rh_empleado bigint, _global boolean)`
- Fuente S3 fila 39; MD5 `62f603b38878515f8de39632e4427618`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.cliente_domicilio, public.consecutivos, public.doc_tipo, public.doc_venta_agrupar, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.inv_producto, public.inv_producto_codigo, public.rh_empleado.
- Escrituras directas detectadas: DELETE FROM public.doc_venta_agrupar; INSERT INTO public.doc_venta_detalle; INSERT INTO public.doc_venta_detalle_impuesto; UPDATE public.consecutivos; UPDATE public.doc_venta_encabezado.
- Dependencias candidatas: sp_doc_venta_detalle_insert [esquema/firma por resolver]; sp_doc_venta_encabezado_insert [esquema/firma por resolver]; sum [esquema/firma por resolver].
- IDs cfg_documento candidatos: 300, 410.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (_global) then`; `if found then`; `return numerofactura;`; `return -1;`; `if not _global then`; `perform (select sp_doc_venta_detalle_insert(`.

### `public.sp_doc_venta_agrupa(_id_doctos integer[], _id_doc_tipo integer, _fecha date, _usuario character varying)`
- Fuente S3 fila 40; MD5 `bda62e25de07be25fa7bd706900714c6`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_tipo, public.doc_venta_detalle, public.doc_venta_encabezado, public.inv_almacen, public.inv_producto.
- Escrituras directas detectadas: UPDATE public.doc_venta_encabezado.
- Dependencias candidatas: sp_doc_venta_detalle_insert [esquema/firma por resolver]; sp_doc_venta_encabezado_insert [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `perform (select sp_doc_venta_detalle_insert(`; `if found then`; `return _id_doc_venta_encabezado;`; `return -1;`.

### `public.sp_doc_venta_agrupa(p_id_doc_tipo integer, p_id_rh_empleado bigint, p_ids character varying)`
- Fuente S3 fila 41; MD5 `b92b121bcf4c58812b4c38b4386c8518`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_relacion, public.doc_venta_detalle, public.doc_venta_encabezado, public.doc_venta_estatus, public.inv_producto, public.inv_producto_codigo.
- Escrituras directas detectadas: INSERT INTO public.doc_relacion; INSERT INTO public.doc_venta_estatus; UPDATE public.doc_venta_detalle; UPDATE public.doc_venta_encabezado.
- Dependencias candidatas: array_a_registro [esquema/firma por resolver]; sp_doc_venta_detalle_insert [esquema/firma por resolver]; sp_doc_venta_encabezado_insert [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _id_cliente is null then`; `return -1;`; `return _id_doc_venta_encabezado;`.

### `public.sp_doc_venta_aplica(bigint, integer, integer, date)`
- Fuente S3 fila 42; MD5 `bbe8c0d14c6478543fbb8e48c6fd9230`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_tipo, public.doc_venta_detalle, public.doc_venta_encabezado, public.inv_costo, public.inv_costo_venta, public.inv_existencia, public.inv_existencia_sobregiro, public.inv_producto, public.inv_saldo.
- Escrituras directas detectadas: DELETE FROM public.inv_costo_venta; INSERT INTO public.inv_costo; INSERT INTO public.inv_existencia_sobregiro; UPDATE public.doc_tipo; UPDATE public.doc_venta_encabezado; UPDATE public.inv_costo; UPDATE public.inv_existencia; UPDATE public.inv_saldo.
- Dependencias candidatas: avg [esquema/firma por resolver]; sp_con_cancela_venta [esquema/firma por resolver]; sp_con_poliza_accion_venta [esquema/firma por resolver]; sp_inv_costo_update [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _id_estatus = 2 then`; `if _id_inv_movimiento_tipo = 4 then`; `if _id_inv_producto_tipo = 1 or _id_inv_producto_tipo = 4 then`; `if _id_inv_existencia is null then`; `elseif _id_inv_producto_tipo = 3 then`; `if _folio_original is null then`; `if _contabiliza then`; `if _id_estatus = 3 then`.

### `public.sp_doc_venta_costo(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 43; MD5 `af93d183fb83a75bca6104adc4ee3831`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.inv_costo_venta.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _costo;`.

### `public.sp_doc_venta_descuento_detalle(_id_detalle bigint, _descuento numeric)`
- Fuente S3 fila 44; MD5 `94bde7cd437b206d99cd0c1c4c4e55a3`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_detalle_impuesto.
- Escrituras directas detectadas: UPDATE public.doc_venta_detalle; UPDATE public.doc_venta_detalle_impuesto.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _descuento > 0 then`; `return _id_detalle;`.

### `public.sp_doc_venta_descuento_detalle(_id_detalle bigint, _descuento numeric, _id_rh_empleado bigint, _observaciones character varying)`
- Fuente S3 fila 45; MD5 `79ee14302b15748ac4ec1b84c0963832`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.doc_venta_detalle, public.doc_venta_detalle_historia, public.doc_venta_detalle_impuesto.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle_historia; UPDATE public.doc_venta_detalle; UPDATE public.doc_venta_detalle_impuesto.
- Dependencias candidatas: ninguna por patrón.
- IDs cfg_documento candidatos: 149.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (select valor from cfg_documento where id = 149) = 1 then`; `if _descuento > 0 then`; `return _id_detalle;`.

### `public.sp_doc_venta_descuento_insert(_id_doc_venta_encabezado bigint, _descuento numeric)`
- Fuente S3 fila 46; MD5 `d7ce250423db07af77fbb00c8b54d581`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado.
- Escrituras directas detectadas: UPDATE public.doc_venta_detalle; UPDATE public.doc_venta_detalle_impuesto; UPDATE public.doc_venta_encabezado.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _id_doc_venta_encabezado;`.

### `public.sp_doc_venta_descuento_insert(_id_doc_venta_encabezado bigint, _descuento numeric, _id_rh_empleado bigint, _observaciones character varying)`
- Fuente S3 fila 47; MD5 `c505653bd55232fcfbbf9816b9a5a520`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.doc_venta_detalle, public.doc_venta_detalle_historia.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle_historia; UPDATE public.doc_venta_detalle.
- Dependencias candidatas: sp_doc_venta_detalle_ajusta [esquema/firma por resolver].
- IDs cfg_documento candidatos: 149.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (select valor from cfg_documento where id = 149) = 1 then`; `perform (select count(*) from (select sp_doc_venta_detalle_ajusta(id) from doc_venta_detalle where id_doc_venta_encabezado = _id_doc_venta_encabezado) as tempo);`; `return _id_doc_venta_encabezado;`.

### `public.sp_doc_venta_detalle_ajusta(_id_doc_venta_detalle bigint)`
- Fuente S3 fila 48; MD5 `3e6256d8683c2d6e01dc87aece122ee8`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle.
- Escrituras directas detectadas: UPDATE public.doc_venta_detalle.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_insert [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _id_doc_venta_detalle;`.

### `public.sp_doc_venta_detalle_delete(_id_doc_detalle bigint, _id_rh_empleado bigint, _observaciones character varying)`
- Fuente S3 fila 49; MD5 `3a0a6d1950cbe97f1f344ca377093b44`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.doc_venta_detalle, public.doc_venta_detalle_caracteristica, public.doc_venta_detalle_componente, public.doc_venta_detalle_concepto, public.doc_venta_detalle_etiqueta, public.doc_venta_detalle_historia, public.doc_venta_detalle_impuesto, public.doc_venta_detalle_ingrediente, public.doc_venta_detalle_propiedad, public.doc_venta_detalle_relacion, public.doc_venta_punto, public.doc_venta_recarga.
- Escrituras directas detectadas: DELETE FROM public.doc_venta_detalle; DELETE FROM public.doc_venta_detalle_caracteristica; DELETE FROM public.doc_venta_detalle_componente; DELETE FROM public.doc_venta_detalle_concepto; DELETE FROM public.doc_venta_detalle_etiqueta; DELETE FROM public.doc_venta_detalle_impuesto; DELETE FROM public.doc_venta_detalle_ingrediente; DELETE FROM public.doc_venta_detalle_propiedad; DELETE FROM public.doc_venta_detalle_relacion; DELETE FROM public.doc_venta_punto; DELETE FROM public.doc_venta_recarga; INSERT INTO public.doc_venta_detalle_historia.
- Dependencias candidatas: ninguna por patrón.
- IDs cfg_documento candidatos: 149.
- Alertas: DML/DDL sobre objetos de catálogo; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (select valor from cfg_documento where id = 149) = 1 then`; `return _id_doc_detalle;`.

### `public.sp_doc_venta_detalle_delete(numerodetalle bigint)`
- Fuente S3 fila 50; MD5 `c589b9cd48e508d6db54813e84d934c3`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_detalle_caracteristica, public.doc_venta_detalle_componente, public.doc_venta_detalle_concepto, public.doc_venta_detalle_etiqueta, public.doc_venta_detalle_impuesto, public.doc_venta_detalle_ingrediente, public.doc_venta_detalle_propiedad, public.prd_conversion_detalle.
- Escrituras directas detectadas: DELETE FROM public.doc_venta_detalle; DELETE FROM public.doc_venta_detalle_caracteristica; DELETE FROM public.doc_venta_detalle_componente; DELETE FROM public.doc_venta_detalle_concepto; DELETE FROM public.doc_venta_detalle_etiqueta; DELETE FROM public.doc_venta_detalle_impuesto; DELETE FROM public.doc_venta_detalle_ingrediente; DELETE FROM public.doc_venta_detalle_propiedad; DELETE FROM public.prd_conversion_detalle.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return numerodetalle;`.

### `public.sp_doc_venta_detalle_impuesto_insert(_id_doc_venta_detalle bigint)`
- Fuente S3 fila 51; MD5 `da70702a0d4940be29a5bf11704d3a95`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente_concepto, public.cliente_inv_producto, public.cliente_inv_producto_impuesto, public.consecutivos, public.doc_impuesto, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.inv_impuesto_venta, public.inv_producto, public.inv_producto_codigo.
- Escrituras directas detectadas: DELETE FROM public.doc_venta_detalle_impuesto; INSERT INTO public.doc_venta_detalle; INSERT INTO public.doc_venta_detalle_impuesto; UPDATE public.consecutivos; UPDATE public.doc_venta_detalle.
- Dependencias candidatas: stp_hos_estado_cuenta_calculo [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if cantidadimpuestoproductoespecial > 0 then`; `return false;`; `if registro.id < 0 then`; `if registro.id > 0 and registro.aceptado = false then`; `return _id_doc_venta_detalle;`.

### `public.sp_doc_venta_detalle_impuesto_insert_tmp(bigint)`
- Fuente S3 fila 52; MD5 `680fe2feccf52b9f25d5ea3d125e0fd3`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_impuesto, public.doc_venta_detalle_impuesto_tmp, public.doc_venta_detalle_tmp, public.inv_impuesto_venta.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle_impuesto_tmp.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _id_doc_venta_detalle;`.

### `public.sp_doc_venta_detalle_impuesto_local(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 53; MD5 `20dd17de8f2ca038a945743f40e51a2f`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_impuesto, public.doc_venta_detalle, public.doc_venta_detalle_impuesto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _impuesto is null then`; `return 0;`; `return _impuesto;`.

### `public.sp_doc_venta_detalle_impuesto_retencion(_id_doc_venta_encabezado bigint, _retencion boolean)`
- Fuente S3 fila 54; MD5 `0ffb2eb782aa427575d5ba496c2a0d24`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_impuesto, public.doc_venta_detalle, public.doc_venta_detalle_impuesto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _impuesto is null then`; `return 0;`; `return abs(_impuesto);`.

### `public.sp_doc_venta_detalle_impuesto_select(_id_doc_venta_encabezado bigint, _id_doc_impuesto bigint)`
- Fuente S3 fila 55; MD5 `68d7dce199c453029cec4ccd397de22d`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.2; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.doc_impuesto, public.doc_venta_detalle, public.doc_venta_detalle_impuesto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _impuesto is null then`; `return 0;`; `return _impuesto;`.

### `public.sp_doc_venta_detalle_impuesto_select(bigint)`
- Fuente S3 fila 56; MD5 `14faea92df094f0e82877137d0afba50`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.2; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.doc_impuesto, public.doc_venta_detalle, public.doc_venta_detalle_impuesto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(round(coalesce(_impuesto, 0), 2) + round(coalesce(_retenciones, 0), 2), 0.0);`.

### `public.sp_doc_venta_detalle_impuesto_select_tmp(_id_rh_empleado bigint)`
- Fuente S3 fila 57; MD5 `f590228a7a556369e1bdcf3f7bf11a69`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_impuesto, public.doc_venta_detalle_impuesto_tmp, public.doc_venta_detalle_tmp.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _impuesto is null then`; `return 0;`; `return _impuesto;`.

### `public.sp_doc_venta_detalle_insert(_id_doc_venta_encabezado bigint, _codigo_inv_producto character varying, _cantidad numeric, _descuento numeric, _precio numeric, _descripcion character varying, _id_inv_producto_extra bigint)`
- Fuente S3 fila 58; MD5 `fdfc192e6b3de9acb4f1af824d971267`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.consecutivos, public.doc_venta_detalle, public.doc_venta_detalle_agrupa, public.doc_venta_detalle_componente, public.doc_venta_encabezado, public.fin_moneda_valor, public.hos_admision, public.inv_ingrediente_detalle, public.inv_ingrediente_encabezado, public.inv_producto, public.inv_producto_codigo, public.rh_empleado.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle; INSERT INTO public.doc_venta_detalle_agrupa; INSERT INTO public.doc_venta_detalle_componente; UPDATE public.consecutivos.
- Dependencias candidatas: sp_doc_venta_descuento_insert [esquema/firma por resolver]; sp_doc_venta_detalle_impuesto_insert [esquema/firma por resolver]; sp_precio_cliente [esquema/firma por resolver].
- IDs cfg_documento candidatos: 101.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (documento.id_rh_clasificacion = 1) then`; `if _pide_tc = 0 then`; `if producto.id_inv_producto_tipo = 5 then`; `if found then`; `perform (select sp_doc_venta_detalle_impuesto_insert(_id));`; `perform (select sp_doc_venta_descuento_insert(id, descuento) from doc_venta_encabezado where id = _id_doc_venta_encabezado);`; `if coalesce(numerogrupo, -1) > 0 then`; `if producto.id_inv_producto_tipo = 4 then`.

### `public.sp_doc_venta_detalle_insert(_id_doc_venta_encabezado bigint, _codigo_inv_producto character varying, _cantidad numeric, _descuento numeric, _precio numeric, _descripcion character varying, _id_inv_producto_extra bigint, _id_inv_ingrediente_encabezado bigint)`
- Fuente S3 fila 59; MD5 `be34f7430cd3dffdafcc1c33c5a53e5b`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.consecutivos, public.doc_venta_detalle, public.doc_venta_detalle_agrupa, public.doc_venta_detalle_componente, public.doc_venta_detalle_ingrediente, public.doc_venta_encabezado, public.fin_moneda_valor, public.hos_admision, public.inv_ingrediente_detalle, public.inv_ingrediente_encabezado, public.inv_producto, public.inv_producto_codigo, public.rh_empleado.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle; INSERT INTO public.doc_venta_detalle_agrupa; INSERT INTO public.doc_venta_detalle_componente; INSERT INTO public.doc_venta_detalle_ingrediente; UPDATE public.consecutivos.
- Dependencias candidatas: sp_doc_venta_descuento_insert [esquema/firma por resolver]; sp_doc_venta_detalle_impuesto_insert [esquema/firma por resolver]; sp_precio_cliente [esquema/firma por resolver].
- IDs cfg_documento candidatos: 101.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (documento.id_rh_clasificacion = 1) then`; `if _pide_tc = 0 then`; `if producto.id_inv_producto_tipo = 5 then`; `if found then`; `perform (select sp_doc_venta_detalle_impuesto_insert(_id));`; `perform (select sp_doc_venta_descuento_insert(id, descuento) from doc_venta_encabezado where id = _id_doc_venta_encabezado);`; `if coalesce(numerogrupo, -1) > 0 then`; `if producto.id_inv_producto_tipo = 4 and coalesce(_id_inv_ingrediente_encabezado, -1) > 0 then`.

### `public.sp_doc_venta_detalle_insert(_id_doc_venta_encabezado bigint, _codigo_inv_producto character varying, _cantidad numeric, _descuento numeric, _precio numeric, _descripcion character varying, _id_inv_producto_extra bigint, _id_inv_ingrediente_encabezado bigint, _observacionesingrediente character varying)`
- Fuente S3 fila 60; MD5 `0e3463c2eae70fbb52b41ce942609ae0`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.consecutivos, public.doc_venta_detalle, public.doc_venta_detalle_agrupa, public.doc_venta_detalle_componente, public.doc_venta_detalle_ingrediente, public.doc_venta_encabezado, public.fin_moneda_valor, public.hos_admision, public.inv_ingrediente_detalle, public.inv_ingrediente_encabezado, public.inv_producto, public.inv_producto_codigo, public.rh_empleado.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle; INSERT INTO public.doc_venta_detalle_agrupa; INSERT INTO public.doc_venta_detalle_componente; INSERT INTO public.doc_venta_detalle_ingrediente; UPDATE public.consecutivos.
- Dependencias candidatas: sp_doc_venta_descuento_insert [esquema/firma por resolver]; sp_doc_venta_detalle_impuesto_insert [esquema/firma por resolver]; sp_precio_cliente [esquema/firma por resolver].
- IDs cfg_documento candidatos: 101.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (documento.id_rh_clasificacion = 1) then`; `if _pide_tc = 0 then`; `if producto.id_inv_producto_tipo = 5 then`; `if found then`; `perform (select sp_doc_venta_detalle_impuesto_insert(_id));`; `perform (select sp_doc_venta_descuento_insert(id, descuento) from doc_venta_encabezado where id = _id_doc_venta_encabezado);`; `if coalesce(numerogrupo, -1) > 0 then`; `if producto.id_inv_producto_tipo = 4 and coalesce(_id_inv_ingrediente_encabezado, -1) > 0 then`.

### `public.sp_doc_venta_detalle_insert(_id_doc_venta_encabezado bigint, _id_inv_producto bigint, _cantidad numeric, _descuento numeric, _precio numeric, _id_inv_ingrediente_encabezado bigint, _observacionesingrediente character varying)`
- Fuente S3 fila 61; MD5 `8f0be1aafefc62b3ad16091737145b37`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_venta_detalle, public.doc_venta_detalle_componente, public.doc_venta_detalle_ingrediente, public.doc_venta_encabezado, public.inv_ingrediente_detalle, public.inv_ingrediente_encabezado, public.inv_producto, public.inv_producto_codigo.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle; INSERT INTO public.doc_venta_detalle_componente; INSERT INTO public.doc_venta_detalle_ingrediente; UPDATE public.consecutivos.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_insert [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if found then`; `perform (select sp_doc_venta_detalle_impuesto_insert(_id));`; `if producto.id_inv_producto_tipo = 3 and coalesce(_id_inv_ingrediente_encabezado, -1) > 0 then`; `return _id;`.

### `public.sp_doc_venta_detalle_insert(bigint, bigint, numeric, numeric, numeric)`
- Fuente S3 fila 62; MD5 `c6fa656aae86a324e177d400525590f0`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_venta_detalle, public.inv_producto, public.inv_producto_codigo.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle; UPDATE public.consecutivos.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_insert [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if found then`; `perform (select sp_doc_venta_detalle_impuesto_insert(_id));`; `return _id;`.

### `public.sp_doc_venta_detalle_insert(bigint, character varying, numeric, numeric, numeric)`
- Fuente S3 fila 63; MD5 `1c1b667aec3dd394bb36fbb7fc8c58a2`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_venta_detalle, public.doc_venta_encabezado, public.inv_producto_codigo.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle; UPDATE public.consecutivos.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_insert [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if found then`; `perform (select sp_doc_venta_detalle_impuesto_insert(_id));`; `return _id;`.

### `public.sp_doc_venta_detalle_insert_empleado(bigint, bigint, numeric, numeric, numeric, bigint)`
- Fuente S3 fila 64; MD5 `a84d7ae2c68348528d22de5c226b3405`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_venta_detalle, public.inv_producto_codigo.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle; UPDATE public.consecutivos.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_insert [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if found then`; `perform (select sp_doc_venta_detalle_impuesto_insert(_id));`; `return _id;`.

### `public.sp_doc_venta_detalle_insert_ing(bigint, bigint, numeric, numeric, numeric, bigint, character varying)`
- Fuente S3 fila 65; MD5 `5720d4039bde7b797567dbec6d1571eb`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_venta_detalle, public.inv_producto_codigo.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle; UPDATE public.consecutivos.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_insert [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if found then`; `perform (select sp_doc_venta_detalle_impuesto_insert(_id));`; `return _id;`.

### `public.sp_doc_venta_detalle_insert_ing_tmp(_id_rh_empleado bigint, _id_inv_producto bigint, _cantidad numeric, _descuento numeric, _precio numeric, _id_ing_padron_adeudos bigint, _descripcion character varying)`
- Fuente S3 fila 66; MD5 `aaf0fc0b6ff5c2144bbe8c73ddad07bb`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle_tmp, public.inv_producto_codigo.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle_tmp.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_insert_tmp [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if found then`; `perform (select sp_doc_venta_detalle_impuesto_insert_tmp(_id));`; `return _id;`.

### `public.sp_doc_venta_detalle_insert_tmp(_id_rh_empleado bigint, _codigo_inv_producto character varying, _cantidad numeric, _descuento numeric, _precio numeric, _descripcion character varying, _id_inv_producto_extra bigint)`
- Fuente S3 fila 67; MD5 `f2907d7ad13abd49cbc35137b0dcb5fe`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle_tmp, public.inv_producto_codigo.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle_tmp.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_insert_tmp [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if found then`; `perform (select sp_doc_venta_detalle_impuesto_insert_tmp(_id));`; `return _id;`.

### `public.sp_doc_venta_detalle_prorratea(_id bigint, _id_detalle bigint)`
- Fuente S3 fila 68; MD5 `9bd0dcda2943129f32feec10ed55c3b9`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_gastos.
- Escrituras directas detectadas: UPDATE public.doc_venta_detalle.
- Dependencias candidatas: sp_doc_venta_detalle_ajusta [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _cantidad > 0 and _gastos > 0 then`; `perform (select sp_doc_venta_detalle_ajusta_pro(_registro.id,_id));`; `perform (select sp_doc_venta_detalle_ajusta(_registro.id));`; `return -1;`; `return _id;`.

### `public.sp_doc_venta_detalle_select(_id_doc_venta_detalle bigint)`
- Fuente S3 fila 69; MD5 `254747fd4963bef92297c2f1c1119374`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_detalle_impuesto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _total + _impuesto;`.

### `public.sp_doc_venta_detalle_select_base(_id_doc_venta_encabezado bigint, _id_doc_impuesto bigint)`
- Fuente S3 fila 70; MD5 `f10c7f88349344a59293fcd96ec3aafa`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_impuesto, public.doc_venta_detalle, public.doc_venta_detalle_impuesto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _base is null then`; `return 0;`; `return _base;`.

### `public.sp_doc_venta_diferencia_cambiaria_impuesto(_id_doc_venta_encabezado bigint, tipocambiopago numeric)`
- Fuente S3 fila 71; MD5 `586fe3932ff851252657532315c685dd`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_select [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return round(coalesce(resultado, 0.00), 2);`.

### `public.sp_doc_venta_diferencia_cambiaria_subtotal(_id_doc_venta_encabezado bigint, tipocambiopago numeric)`
- Fuente S3 fila 72; MD5 `50fc88c8e405e79877c5ce54adf60ca7`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_select_subtotal [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return round(coalesce(resultado, 0.00), 2);`.

### `public.sp_doc_venta_diferencia_cambiaria_total(_id_doc_venta_encabezado bigint, tipocambiopago numeric)`
- Fuente S3 fila 73; MD5 `bbd714a679b701c50c8dfc8ea963d389`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_total_select [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return round(coalesce(resultado, 0.00), 2);`.

### `public.sp_doc_venta_distribuye(_id_doc_tipo integer, _id_rh_empleado bigint, _id_doc_venta_encabezado bigint, _ids character varying)`
- Fuente S3 fila 74; MD5 `de00655fe875838cd00f5d90657cd0c5`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_encabezado, public.inv_producto, public.inv_producto_codigo.
- Escrituras directas detectadas: UPDATE public.doc_venta_encabezado.
- Dependencias candidatas: array_a_registro [esquema/firma por resolver]; sp_doc_venta_detalle_insert [esquema/firma por resolver]; sp_doc_venta_encabezado_insert [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `perform (select sp_doc_venta_detalle_insert(`; `return _id_doc_venta_encabezado_nuevo;`.

### `public.sp_doc_venta_divide(_id_doc_venta_encabezado_origen bigint, _id_cliente integer, _id_cliente_domicilio integer, _id_rh_empleado bigint, _importe numeric, _id_doc_tipo bigint)`
- Fuente S3 fila 75; MD5 `919917bc1d712d11f7fc0d240aefaddc`; retorno `integer`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.doc_corte, public.doc_impuesto, public.doc_tipo, public.doc_venta_encabezado, public.inv_almacen, public.inv_impuesto_venta, public.inv_producto_codigo, public.rh_empleado.
- Escrituras directas detectadas: UPDATE public.doc_venta_encabezado.
- Dependencias candidatas: _sp_doc_procesa [esquema/firma por resolver]; sp_doc_venta_detalle_insert [esquema/firma por resolver]; sp_doc_venta_encabezado_insert [esquema/firma por resolver]; sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sum [esquema/firma por resolver].
- IDs cfg_documento candidatos: 38.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `perform (select sp_doc_venta_detalle_insert(`; `if found then`; `if _estatus_origen = 2 then`; `if _error = -5 then`; `return -5;`; `return _id_doc_venta_encabezado;`; `return -1;`; `return -2;`.

### `public.sp_doc_venta_divide(_id_doc_venta_encabezado_origen bigint, _id_cliente integer, _id_cliente_domicilio integer, _id_rh_empleado bigint, _importe numeric, _id_doc_tipo bigint, _folio bigint, _propina numeric)`
- Fuente S3 fila 76; MD5 `4f24a554a092844bcade1fba949d2d7e`; retorno `integer`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.doc_corte, public.doc_impuesto, public.doc_tipo, public.doc_venta_encabezado, public.doc_venta_estatus, public.inv_almacen, public.inv_impuesto_venta, public.inv_producto_codigo, public.rh_empleado.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_estatus; UPDATE public.doc_venta_encabezado.
- Dependencias candidatas: _sp_doc_procesa [esquema/firma por resolver]; sp_doc_venta_detalle_insert [esquema/firma por resolver]; sp_doc_venta_encabezado_insert [esquema/firma por resolver]; sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sum [esquema/firma por resolver].
- IDs cfg_documento candidatos: 38.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `perform (select sp_doc_venta_detalle_insert(`; `if found then`; `if _estatus_origen = 2 then`; `if _cantidad_cobro = 1 then`; `if _error = -5 then`; `return -5;`; `return _id_doc_venta_encabezado;`; `return -1;`.

### `public.sp_doc_venta_divide(_id_doc_venta_encabezado_origen bigint, _id_cliente integer, _id_rh_empleado bigint, _importe numeric)`
- Fuente S3 fila 77; MD5 `122cc80110f426be20a3070b4a621e2f`; retorno `integer`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.doc_tipo, public.doc_venta_encabezado, public.inv_almacen, public.rh_empleado.
- Escrituras directas detectadas: UPDATE public.doc_venta_encabezado.
- Dependencias candidatas: sp_doc_venta_aplica [esquema/firma por resolver]; sp_doc_venta_detalle_insert [esquema/firma por resolver]; sp_doc_venta_encabezado_insert [esquema/firma por resolver]; sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sum [esquema/firma por resolver].
- IDs cfg_documento candidatos: 38.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `perform (select sp_doc_venta_detalle_insert(`; `if found then`; `perform ( select sp_doc_venta_aplica( cast(_id_doc_venta_encabezado as bigint), cast(_id_rh_empleado as integer), 2, _fecha ) );`; `return _id_doc_venta_encabezado;`; `return -1;`; `return -2;`.

### `public.sp_doc_venta_encabezado_caja(bigint, bigint, date, integer, character varying, character varying, character varying, bigint, bigint, integer, integer, integer, bigint)`
- Fuente S3 fila 78; MD5 `8fddf453a59229ed614e9a5b73d2bd14`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_tipo, public.doc_venta_encabezado.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_encabezado; UPDATE public.consecutivos.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return -3;`; `if _mesa_disponible is null then`; `return _id;`.

### `public.sp_doc_venta_encabezado_caja(bigint, bigint, date, integer, character varying, character varying, character varying, bigint, integer, integer, integer, bigint)`
- Fuente S3 fila 79; MD5 `a962876055ede16b8d8d7fa763f3c355`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_tipo, public.doc_venta_encabezado.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_encabezado; UPDATE public.consecutivos.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return -3;`; `if _mesa_disponible is null then`; `return _id;`.

### `public.sp_doc_venta_encabezado_delete(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 80; MD5 `504e81b1568fef626c86b20201626b46`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_relacion, public.doc_venta_detalle, public.doc_venta_detalle_caracteristica, public.doc_venta_detalle_componente, public.doc_venta_detalle_extra, public.doc_venta_detalle_historia, public.doc_venta_detalle_impuesto, public.doc_venta_detalle_ingrediente, public.doc_venta_detalle_propiedad, public.doc_venta_detalle_relacion, public.doc_venta_encabezado, public.doc_venta_encabezado_extra, public.doc_venta_encabezado_var, public.fin_prestamo_tabla.
- Escrituras directas detectadas: DELETE FROM public.doc_relacion; DELETE FROM public.doc_venta_detalle; DELETE FROM public.doc_venta_detalle_caracteristica; DELETE FROM public.doc_venta_detalle_componente; DELETE FROM public.doc_venta_detalle_extra; DELETE FROM public.doc_venta_detalle_historia; DELETE FROM public.doc_venta_detalle_impuesto; DELETE FROM public.doc_venta_detalle_ingrediente; DELETE FROM public.doc_venta_detalle_propiedad; DELETE FROM public.doc_venta_detalle_relacion; DELETE FROM public.doc_venta_encabezado; DELETE FROM public.doc_venta_encabezado_extra; DELETE FROM public.doc_venta_encabezado_var; UPDATE public.fin_prestamo_tabla.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (select id_doc_estatus from doc_venta_encabezado where id = _id_doc_venta_encabezado) not in(1) then`; `return false;`; `if (select count(id) from doc_relacion where id_doc_venta_encabezado_origen = _id_doc_venta_encabezado) > 0 then`; `return _id_doc_venta_encabezado;`.

### `public.sp_doc_venta_encabezado_extra(_id_doc_venta_encabezado bigint, _texto01 character varying, _numero01 numeric, _fecha_devolucion date, _id_sat_usocfdi bigint, _id_doc_venta_metodopago bigint, _anticipo boolean, _id_sat_tipo_operacion bigint, _id_sat_tipo_comite bigint, _id_sat_tipo_ambito bigint, _id_sat_tipo_relacion bigint, _id_doc_venta_relacion bigint, _ine_contabilidad character varying)`
- Fuente S3 fila 81; MD5 `a8bc90cbb99501bb27e6e49caaa6db22`; retorno `boolean`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.doc_venta_encabezado, public.doc_venta_encabezado_extra.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_encabezado_extra; UPDATE public.cliente; UPDATE public.doc_venta_encabezado_extra.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _id > 0 then`; `return true;`; `return false;`.

### `public.sp_doc_venta_encabezado_extra(_id_doc_venta_encabezado bigint, _texto01 character varying, _numero01 numeric, _fecha_entrega date)`
- Fuente S3 fila 82; MD5 `daf3b5844f8e9f93bbdb50998fc526f9`; retorno `boolean`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_encabezado_extra.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_encabezado_extra; UPDATE public.doc_venta_encabezado_extra.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _id > 0 then`; `return true;`; `return false;`.

### `public.sp_doc_venta_encabezado_extra(_id_doc_venta_encabezado bigint, _texto01 character varying, _numero01 numeric, _fecha_entrega date, _fecha_devolucion date, _id_sat_usocfdi bigint, _id_doc_venta_metodopago bigint, _anticipo boolean)`
- Fuente S3 fila 83; MD5 `d0d29a6fa2c7f640648d9d47f91056ce`; retorno `boolean`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_encabezado_extra.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_encabezado_extra; UPDATE public.doc_venta_encabezado_extra.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _id > 0 then`; `return true;`; `return false;`.

### `public.sp_doc_venta_encabezado_extra(_id_doc_venta_encabezado bigint, _texto01 character varying, _numero01 numeric, _fecha_entrega date, _fecha_devolucion date, _id_sat_usocfdi bigint, _id_doc_venta_metodopago bigint, _anticipo boolean, _id_sat_tipo_operacion bigint, _id_sat_tipo_comite bigint, _id_sat_tipo_ambito bigint, _id_sat_tipo_relacion bigint, _id_doc_venta_relacion bigint, _ine_contabilidad character varying)`
- Fuente S3 fila 84; MD5 `2b0dd53c7ad47f11020f26879a512147`; retorno `boolean`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.doc_venta_encabezado, public.doc_venta_encabezado_extra.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_encabezado_extra; UPDATE public.cliente; UPDATE public.doc_venta_encabezado_extra.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _id > 0 then`; `return true;`; `return false;`.

### `public.sp_doc_venta_encabezado_impuesto(bigint)`
- Fuente S3 fila 85; MD5 `f759dfd74a93323c47e3f31ea8332f14`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_detalle_impuesto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _subtotal ;`.

### `public.sp_doc_venta_encabezado_insert(_id_cliente bigint, _id_doc_tipo bigint, _fecha date, _dias bigint, _observaciones character varying, _domicilio character varying, _referencia character varying, _id_rh_empleado bigint, _id_cliente_domicilio bigint)`
- Fuente S3 fila 86; MD5 `5b8f66937a6da32f5343e2562f163368`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.consecutivos, public.doc_tipo, public.doc_venta_encabezado.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_encabezado; UPDATE public.consecutivos.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _id;`.

### `public.sp_doc_venta_encabezado_insert(_id_cliente bigint, _id_doc_tipo bigint, _fecha date, _observaciones character varying, _id_cliente_domicilio bigint, _id_rh_empleado bigint, _id_inv_almacen bigint, _id_doc_estatus bigint)`
- Fuente S3 fila 87; MD5 `2df658e948e81d1613b95ecfdf26fd11`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_venta_encabezado.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_encabezado; UPDATE public.consecutivos.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _id;`.

### `public.sp_doc_venta_encabezado_insert(bigint, bigint, date, integer, character varying, character varying, character varying, bigint, bigint, integer, integer, integer)`
- Fuente S3 fila 88; MD5 `8eae4ad08e81999772f04035c23082a3`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_tipo, public.doc_venta_encabezado.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_encabezado; UPDATE public.consecutivos.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return -3;`; `if _mesa_disponible is null then`; `return _id;`.

### `public.sp_doc_venta_encabezado_insert(bigint, character varying, date, integer, character varying, character varying, character varying, character varying, character varying, integer, bigint)`
- Fuente S3 fila 89; MD5 `79daa1694018a514eba1f1df7bba1d3d`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_tipo, public.doc_venta_encabezado, public.inv_almacen, public.rh_empleado.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_encabezado; UPDATE public.consecutivos.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _id;`.

### `public.sp_doc_venta_encabezado_insert(bigint, character varying, date, integer, character varying, character varying, character varying, character varying, character varying, integer, integer)`
- Fuente S3 fila 90; MD5 `a6b12114e9de976267e2986ea0d08f66`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_tipo, public.doc_venta_encabezado, public.inv_almacen, public.rh_empleado.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_encabezado; UPDATE public.consecutivos.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _id;`.

### `public.sp_doc_venta_encabezado_inserta_web()`
- Fuente S3 fila 91; MD5 `472c21bc4c1edb2f02281ca7d797e43e`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.cliente_domicilio, public.consecutivos, public.doc_venta_encabezado.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_encabezado; UPDATE public.consecutivos.
- Dependencias candidatas: ninguna por patrón.
- IDs cfg_documento candidatos: 226, 300.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _id;`.

### `public.sp_doc_venta_encabezado_saldo(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 92; MD5 `1a8233dca3cd3f568b0e76670c0b50b6`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.3; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.fin_movimiento_venta_referencia.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(respuesta, 0.00);`.

### `public.sp_doc_venta_encabezado_select(bigint)`
- Fuente S3 fila 93; MD5 `5b513b9e546e5bc36927d6f426ab6a63`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_select_descuento_detalle_2 [esquema/firma por resolver]; sp_doc_venta_encabezado_select_importe [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(_subtotal, 0);`.

### `public.sp_doc_venta_encabezado_select_descuento(bigint)`
- Fuente S3 fila 94; MD5 `a0c089a6e53b6f33ee5276d876bee091`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.2; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return trunc(coalesce(_descuento_gral, 0), 2);`.

### `public.sp_doc_venta_encabezado_select_descuento_detalle(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 95; MD5 `c9615ade9b9ca502a038195e89ff04d4`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(_descuento_gral, 0);`.

### `public.sp_doc_venta_encabezado_select_descuento_detalle_2(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 96; MD5 `c7eb8c1021982f4136587126547701ca`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.2; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(_descuento_gral, 0);`.

### `public.sp_doc_venta_encabezado_select_importe(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 97; MD5 `7736f410df6fb767da97829ae9778fd8`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.2; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.doc_venta_detalle.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(subtotal, 0);`.

### `public.sp_doc_venta_encabezado_select_subtotal(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 98; MD5 `7810c6d20dce60877a4dc981b19a3e81`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.2; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_select_descuento_detalle_2 [esquema/firma por resolver]; sp_doc_venta_encabezado_select_importe [esquema/firma por resolver]; sp_doc_venta_encabezado_select_subtotal_anticipo [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(_subtotal, 0) - sp_doc_venta_encabezado_select_subtotal_anticipo(_id_doc_venta_encabezado);`.

### `public.sp_doc_venta_encabezado_select_subtotal_anticipo(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 99; MD5 `04819dd020b9f95041b7e7a432b87810`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.2; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_encabezado, public.doc_venta_encabezado_anticipo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(_subtotal, 0);`.

### `public.sp_doc_venta_encabezado_select_subtotal_concepto(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 100; MD5 `b484c21cd9dbc5b0e56369798eff7884`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente_concepto, public.doc_venta_detalle, public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(_subtotal, 0);`.

### `public.sp_doc_venta_encabezado_select_subtotal_tmp(_id_rh_empleado bigint)`
- Fuente S3 fila 101; MD5 `03189d7f8cb42340fb5f0c2dbade53d6`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle_tmp.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _subtotal;`.

### `public.sp_doc_venta_encabezado_select_total_concepto(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 102; MD5 `cb2961ea37b2572b0f5bfec4f863f519`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente_concepto, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(_subtotal, 0);`.

### `public.sp_doc_venta_encabezado_total_extras(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 103; MD5 `b4d144acf492df22a0911a5defb124b6`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle_extra.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(_extras, 0.00);`.

### `public.sp_doc_venta_encabezado_total_select(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 104; MD5 `21af125a5dcb1250269761800dfbbef5`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.2; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_select [esquema/firma por resolver]; sp_doc_venta_encabezado_select_subtotal [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(_total, 0.00);`.

### `public.sp_doc_venta_encabezado_total_select_tmp(_id_rh_empleado bigint)`
- Fuente S3 fila 105; MD5 `ce7fdd29c7662439b883c1746e18a803`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle_impuesto_tmp, public.doc_venta_detalle_tmp.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _total;`.

### `public.sp_doc_venta_encabezado_update(_id_cliente bigint, _id_doc_tipo bigint, _fecha date, _dias integer, _observaciones character varying, _domicilio character varying, _referencia character varying, _id_rh_empleado bigint, _id_cliente_domicilio bigint, _id bigint)`
- Fuente S3 fila 106; MD5 `157248235931e4e308d7f7af5fa8bcea`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_tipo, public.doc_venta_encabezado.
- Escrituras directas detectadas: UPDATE public.doc_venta_encabezado.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if found then`; `return respuesta;`.

### `public.sp_doc_venta_impuesto_moneda(bigint)`
- Fuente S3 fila 107; MD5 `c9240cdf7c68753fe5316f796555ba8e`; retorno `double precision`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_impuesto, public.doc_venta_detalle, public.doc_venta_detalle_impuesto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _impuesto is null then`; `return 0;`; `return _impuesto;`.

### `public.sp_doc_venta_pago_insert(date, character varying, numeric, character varying, bigint, bigint)`
- Fuente S3 fila 108; MD5 `d561fc971e5a28e3cde39b2a2208ab57`; retorno `integer`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_cobro, public.doc_venta_encabezado, public.doc_venta_pago.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_pago; UPDATE public.doc_venta_encabezado.
- Dependencias candidatas: sp_contabiliza_cobro [esquema/firma por resolver]; sp_doc_venta_encabezado_select [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if found then`; `perform (select sp_contabiliza_cobro(_referencia, _fecha, _tipopago, _importe ));`; `return _id_doc_encabezado;`; `return -1;`.

### `public.sp_doc_venta_pago_select(bigint)`
- Fuente S3 fila 109; MD5 `ecbc0ef57ab5012dbf346d1554732674`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_pago.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _subtotal;`.

### `public.sp_doc_venta_subtotal_moneda(bigint)`
- Fuente S3 fila 110; MD5 `7d3f8c4330ca236d702813c7d2aafce8`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _subtotal;`.

### `public.sp_doc_venta_total_moneda(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 111; MD5 `ba93191d3879f28eac61897e9818a00b`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_total_select [esquema/firma por resolver].
- IDs cfg_documento candidatos: 289.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (select id_fin_moneda from doc_venta_encabezado where id = _id_doc_venta_encabezado) = (select valor from cfg_documento where id = 289) then`; `return coalesce(_total, 0.00);`.

### `public.sp_inv_costo_update(bigint, numeric, bigint)`
- Fuente S4 fila 20; MD5 `2197220fcb577204d9e9cae95f1d1e5a`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.inv_costo, public.inv_costo_venta, public.inv_existencia.
- Escrituras directas detectadas: INSERT INTO public.inv_costo_venta; UPDATE public.inv_costo; UPDATE public.inv_existencia.
- Dependencias candidatas: ninguna por patrón.
- IDs cfg_documento candidatos: 5.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _valuacion = 1 then`; `if _registro.existencia >= _sobrante then`; `if _registro.id_doc_compra_encabezado = -1 then`; `return _costo;`.

### `public.sp_inv_stock_cancela_procesa(_id_inv_producto bigint, _id_inv_almacen bigint, _id_inv_ubicacion bigint, _id_doc_venta_detalle bigint, _cantidad numeric, _tipo bigint, _id_doc_venta_estatus bigint)`
- Fuente S4 fila 21; MD5 `cb6150561828670c953bdff480328cc9`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_compra_detalle, public.inv_ingrediente_detalle, public.inv_ingrediente_encabezado, public.inv_producto, public.inv_stock, public.inv_stock_auxiliar.
- Escrituras directas detectadas: INSERT INTO public.inv_stock_auxiliar.
- Dependencias candidatas: sp_inv_stock [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _id_inv_producto_tipo = 1 then`; `if (select`; `if _tipo = 1 then`; `elseif _tipo = 3 then`; `if _id_inv_producto_tipo = 3 then`; `perform (select sp_inv_stock_cancela_procesa(_registro.id_inv_producto, _id_inv_almacen, _id_inv_ubicacion, _id_doc_venta_detalle, _registro.cantidad, 3, _id_doc_venta_estatus));`; `return 1;`.

### `public.sp_inv_stock_cancela_venta(_id_doc_venta_encabezado bigint, _id_doc_venta_estatus bigint)`
- Fuente S3 fila 112; MD5 `d62e379b77f04c5ad2b70a0cd180020d`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_estatus_tipo, public.doc_venta_encabezado, public.doc_venta_estatus, public.inv_stock, public.inv_stock_auxiliar.
- Escrituras directas detectadas: INSERT INTO public.inv_stock_auxiliar.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _id_doc_venta_encabezado;`.

### `public.sp_inv_stock_venta_cancela(_id_doc_venta_encabezado bigint, _id_doc_venta_estatus bigint)`
- Fuente S3 fila 113; MD5 `d394dd1d25e7f2a55088deef41b11bb3`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_tipo, public.doc_tipo_saldo, public.doc_venta_detalle, public.doc_venta_encabezado, public.inv_producto, public.inv_saldo_tipo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_inv_stock_cancela_procesa [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (select modulo from doc_tipo where id = (select id_doc_tipo from doc_venta_encabezado where id = _id_doc_venta_encabezado) ) <> 18 then`; `return 0;`; `return 1;`.

### `public.sp_poliza_insert_detalle(_id_encabezado bigint, _descripcion character varying, _cuenta character varying, _tc numeric, _cargo_me numeric, _abono_me numeric, _cargo numeric, _abono numeric, _referencia character varying, _id_cc_catalogo bigint, _id_detalle bigint)`
- Fuente S4 fila 22; MD5 `cf0ddf95c9be445ed760b4668e806cd8`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.con_catalogo, public.con_poliza_detalle, public.consecutivos.
- Escrituras directas detectadas: INSERT INTO public.con_poliza_detalle; UPDATE public.con_poliza_detalle; UPDATE public.consecutivos.
- Dependencias candidatas: ninguna por patrón.
- IDs cfg_documento candidatos: 289.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _id_detalle > 0 then`; `if _id_cc_catalogo > 0 then`; `if cuenta.id_fin_moneda = cuenta.valor then`; `return _id;`.

### `public.sp_poliza_insert_detalle(_id_encabezado bigint, _descripcion character varying, _cuenta character varying, _tc numeric, _cargo_me numeric, _abono_me numeric, _cargo numeric, _abono numeric, _referencia character varying, _id_cc_catalogo bigint, _id_fin_agrupador bigint, _id_detalle bigint)`
- Fuente S4 fila 23; MD5 `1cb143da32a3a4a1985cf648f258e931`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.con_catalogo, public.con_poliza_detalle, public.consecutivos.
- Escrituras directas detectadas: INSERT INTO public.con_poliza_detalle; UPDATE public.con_poliza_detalle; UPDATE public.consecutivos.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _id_detalle > 0 then`; `if _id_cc_catalogo > 0 then`; `return _id;`.

### `public.sp_poliza_insert_detalle(bigint, text, text, numeric, numeric, text, bigint, bigint)`
- Fuente S4 fila 24; MD5 `1251a569d0f086f93f8e710d3eba21c2`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.con_catalogo, public.con_poliza_detalle, public.consecutivos.
- Escrituras directas detectadas: INSERT INTO public.con_poliza_detalle; UPDATE public.con_poliza_detalle; UPDATE public.consecutivos.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _id_detalle > 0 then`; `if _id_cc_catalogo > 0 then`; `return _id;`.

### `public.sp_poliza_insert_encabezado(_descripcion character varying, _fecha date, _tipo character varying, _id_estatus bigint, _id_periodo bigint)`
- Fuente S4 fila 25; MD5 `449ba97e7ffb29290037d093245ff407`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.con_poliza_consecutivo, public.con_poliza_encabezado, public.con_poliza_tipo, public.consecutivos.
- Escrituras directas detectadas: INSERT INTO public.con_poliza_consecutivo; INSERT INTO public.con_poliza_encabezado; UPDATE public.con_poliza_consecutivo; UPDATE public.consecutivos.
- Dependencias candidatas: ninguna por patrón.
- IDs cfg_documento candidatos: 289.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _id;`.

### `public.sp_precio_cliente(_id_cliente bigint, _id_cliente_domicilio bigint, _id_inv_almacen bigint, _id_inv_precio bigint, _codigo character varying)`
- Fuente S4 fila 26; MD5 `433bdaad02651268d50b9f991ee6737f`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.inv_precio_producto, public.inv_precio_producto_cliente, public.inv_producto, public.inv_producto_codigo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _precio is null then`; `return _precio;`.

### `public.sp_precio_cliente(_id_cliente bigint, _id_inv_almacen bigint, _id_inv_precio bigint, _codigo character varying)`
- Fuente S4 fila 27; MD5 `ee8896fccab08caf9c58d837b61f9c25`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.inv_precio_producto, public.inv_precio_producto_cliente, public.inv_producto, public.inv_producto_codigo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _precio is null then`; `return coalesce(_precio, 0.0);`.

### `public.sp_precio_cliente(_id_cliente bigint, _id_inv_almacen bigint, _id_inv_precio bigint, _codigo character varying, _parametros character varying[])`
- Fuente S4 fila 28; MD5 `38299ca623552199f17d5d6ae4bf78d6`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.inv_precio_producto, public.inv_precio_producto_cliente, public.inv_producto, public.inv_producto_codigo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: _exec_formula [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _precio is null then`; `return _precio;`.

### `public.sp_precio_cliente(_id_cliente bigint, _id_inv_producto bigint, _id_inv_precio bigint, _cantidad numeric)`
- Fuente S4 fila 29; MD5 `419f7a576d03d5869fde0fd0171e7cfa`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.cliente, public.fin_moneda, public.inv_precio_producto, public.inv_precio_producto_cliente, public.inv_producto, public.inv_producto_codigo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: _exec_formula [esquema/firma por resolver]; sp_precio_tipo_cambio [esquema/firma por resolver]; stp_fin_tipocambio [esquema/firma por resolver].
- IDs cfg_documento candidatos: 289.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _precio is null then`; `if (select operacion from fin_moneda where id = _id_fin_moneda_costo) = 1 then`; `elseif (select operacion from fin_moneda where id = _id_fin_moneda_costo) = 2 then`; `return round(coalesce(_precio, 0.0), 4);`.

### `public.sp_precio_cliente(_id_doc_venta_encabezado bigint, _id_inv_producto bigint)`
- Fuente S4 fila 30; MD5 `9626ef53f2884fa429e8bb08dcbef3df`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.doc_tipo, public.doc_venta_encabezado, public.fin_moneda, public.inv_precio_producto, public.inv_precio_producto_cliente, public.inv_producto, public.inv_producto_catalogo, public.inv_producto_codigo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: _exec_formula [esquema/firma por resolver]; sp_precio_tipo_cambio [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _precio is null then`; `return _precio;`.

### `public.sp_precio_cliente(_id_doc_venta_encabezado bigint, _id_inv_producto bigint, _id_inv_precio_producto bigint)`
- Fuente S4 fila 31; MD5 `d7ee751963eab32dc7fae337baef1336`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.cliente, public.doc_tipo, public.doc_venta_encabezado, public.fin_moneda, public.inv_precio_funcion, public.inv_precio_funcion_producto, public.inv_precio_producto, public.inv_precio_producto_cliente, public.inv_producto, public.inv_producto_codigo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: _exec_formula [esquema/firma por resolver]; fn_evaluar [esquema/firma por resolver]; sp_precio_tipo_cambio [esquema/firma por resolver]; stp_fin_tipocambio [esquema/firma por resolver]; sum [esquema/firma por resolver].
- IDs cfg_documento candidatos: 289.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _precio is null then`; `if (select operacion from fin_moneda where id = _id_fin_moneda_costo) = 1 then`; `elseif (select operacion from fin_moneda where id = _id_fin_moneda_costo) = 2 then`; `return round(coalesce(_precio, 0.0), 4);`.

### `public.sp_precio_tipo_cambio(_id_fin_moneda bigint, _fecha date)`
- Fuente S4 fila 32; MD5 `58cb7b6c7ecd092a4c8733001f0f6f22`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.fin_moneda_valor.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(_precio, 1.00);`.

### `public.sp_valida_fecha(_fecha date)`
- Fuente S4 fila 33; MD5 `b95b9c4f79de31bbfd3d895eea702dce`; retorno `boolean`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.con_periodo, public.con_periodo_cierre.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(case when _respuesta > 0 then true else false end, false);`.

### `public.stp_clb_membresia_adeudo_descripcion(_id_clb_membresia_adeudo bigint)`
- Fuente S4 fila 34; MD5 `d2e4f6e0f4fb86eb7e4c53bce501f2fd`; retorno `character varying`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.clb_membresia_adeudo, public.inv_producto, public.periodo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (select id_inv_producto from clb_membresia_adeudo where id = _id_clb_membresia_adeudo ) = 90 then`; `return respuesta;`.

### `public.stp_doc_venta_comision(_id_rh_empleado bigint)`
- Fuente S3 fila 114; MD5 `0da6f04256f190ade772de065a6cf437`; retorno `TABLE(id bigint, fecha date, pago date, folio character varying, descripcion character varying, porcentaje numeric, comision numeric, estatus character varying, nomina character varying)`; lenguaje sql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.doc_estatus, public.doc_tipo, public.doc_venta_comision, public.doc_venta_detalle, public.doc_venta_encabezado, public.doc_venta_estatus, public.inv_producto, public.nom_nomina, public.nom_prenomina_percepcion, public.rh_empleado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: array_a_registro [esquema/firma por resolver].
- IDs cfg_documento candidatos: 1.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `public.stp_doc_venta_comision_detalle(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 115; MD5 `39002caab0eeff62cda2f644fe2ab45d`; retorno `TABLE(id bigint, vendedor character varying, descripcion character varying, estatus character varying, porcentaje numeric, comision numeric)`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_estatus, public.doc_venta_comision, public.doc_venta_detalle, public.inv_producto, public.rh_empleado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return query`.

### `public.stp_doc_venta_corte_cobros(numerocorte bigint)`
- Fuente S3 fila 116; MD5 `fcfd02065b69baeff0595288f5a02f46`; retorno `TABLE(id_doc_cobro bigint, "Descripcion" character varying, "Importe" numeric)`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_cobro, public.doc_corte, public.doc_corte_caja, public.doc_venta_encabezado, public.doc_venta_estatus.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return query`.

### `public.stp_doc_venta_corte_detalle(numerocorte bigint)`
- Fuente S3 fila 117; MD5 `4157880c2b7876a1c10a1297fd02ac60`; retorno `TABLE("Cantidad" numeric, "Descripcion" character varying, "Total" numeric)`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_corte_caja, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.inv_producto, public.inv_producto_codigo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return query`.

### `public.stp_doc_venta_corte_documentos(numerocorte bigint, numerocobro bigint)`
- Fuente S3 fila 118; MD5 `a090dea40bc5171ac2b1aafb674c53d8`; retorno `TABLE(id bigint, "Fecha" date, "Folios" character varying, "Total" numeric, "Cobro" numeric)`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_cobro, public.doc_corte, public.doc_tipo, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return query`.

### `public.stp_doc_venta_variable_listado(_id_rh_empleado bigint, _referencia character varying)`
- Fuente S3 fila 119; MD5 `f9feb0aaf26ae1cd17808ccc004366ec`; retorno `TABLE(id bigint, descripcion character varying)`; lenguaje sql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_variable.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `public.stp_fin_movimiento_venta_aplicada(_id_rh_empleado bigint, _id_cliente bigint)`
- Fuente S3 fila 120; MD5 `0dfe85af8879f4426ca7b7ccaad9c0bc`; retorno `TABLE(id bigint, "Fecha" date, "Folio" character varying, "Saldo" numeric, "Moneda" character varying)`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.doc_tipo, public.doc_venta_encabezado, public.fin_moneda, public.fin_venta_agrupar.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return query`.

### `public.stp_fin_movimiento_venta_pendiente(_id_rh_empleado bigint, _id_cliente bigint, _referencia character varying)`
- Fuente S3 fila 121; MD5 `699575333d1ee1ff626f6d9ae83f6788`; retorno `TABLE(id bigint, "Fecha" date, "Sucursal" character varying, "Folio" character varying, "Saldo" numeric, "Moneda" character varying)`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.cliente_domicilio, public.doc_tipo, public.doc_venta_encabezado, public.fin_moneda, public.fin_venta_agrupar.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: array_a_registro [esquema/firma por resolver]; sp_doc_venta_encabezado_saldo [esquema/firma por resolver]; sum [esquema/firma por resolver].
- IDs cfg_documento candidatos: 320.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return query`.

### `public.stp_hos_estado_cuenta_calculo(porcentaje numeric, funcion character varying, _id_doc_venta_encabezado bigint)`
- Fuente S4 fila 35; MD5 `e473ef9df054ea8e076f0c371148908a`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: SQL dinámico o EXECUTE.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if funcionlocal is not null then`; `return coalesce(clienteprecio, 0.00);`.

### `public.stp_venta_detalle(_id_doc_venta_encabezado bigint)`
- Fuente S4 fila 36; MD5 `dd7a96da76455d5378ddef7f73283626`; retorno `TABLE(id bigint, concepto bigint, aceptado boolean, etiqueta character varying, cantidad numeric, codigo character varying, sku character varying, unidad character varying, "Codigo SAT" character varying, descripcion character varying, precio numeric, descuento numeric, importe numeric)`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_impuesto, public.doc_venta_detalle, public.doc_venta_detalle_concepto, public.doc_venta_detalle_etiqueta, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.inv_producto, public.producto_unidad_equivale_detalle, public.ren_equipo, public.sat_claveprodserv, public.tal_equipo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: stp_venta_detalle_propiedades [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (true) then`; `return query`.

### `public.stp_venta_detalle_propiedades(_id bigint)`
- Fuente S4 fila 37; MD5 `74217995f0310d51d2c2c4caddb3b424`; retorno `character varying`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_compra_detalle, public.doc_compra_detalle_propiedad, public.doc_venta_detalle, public.doc_venta_detalle_propiedad, public.inv_producto, public.inv_producto_codigo, public.inv_propiedad.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return e'' || _respuesta;`.

### `public.tr_doc_venta_comision()`
- Fuente S3 fila 122; MD5 `ad05f1b0690cb1b533cdee3bcf94186c`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (old.id_doc_estatus not in(1) and old.comision <> new.comision) then`; `return false;`; `return new;`.

### `public.tr_doc_venta_detalle_prod()`
- Fuente S3 fila 123; MD5 `d2e36be22e51c1d1e3c695d07bf6bcc2`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle_prod, public.prd_lineas.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: trigger/NEW/OLD; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return false;`; `return new;`.

### `public.tr_doc_venta_encabezado_sat()`
- Fuente S3 fila 124; MD5 `180904923f44f6c1412ebb82d3933a23`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (tg_op = '') then`; `if coalesce(_estatus, '') = '' then`; `elseif coalesce(_estatus, '') = '' then`; `return new;`.

### `public.xslt_process(text, text)`
- Fuente S4 fila 38; MD5 `06d4c24ef3cc06515d22677a55d48ae6`; retorno `text`; lenguaje c; prokind f; volatilidad i; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `public.xslt_process(text, text, text)`
- Fuente S4 fila 39; MD5 `eac5f9b065297245bbac5f6021c13fc0`; retorno `text`; lenguaje c; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `venta.cliente_buscar(_id_empleado bigint, _filtro character varying)`
- Fuente S3 fila 125; MD5 `92f45e5917054347a570699d677eedb0`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(resultado, '');`.

### `venta.cliente_domicilio_buscar(_id_empleado bigint, _referencia character varying)`
- Fuente S3 fila 126; MD5 `29f4e2480b910350368a3ed1e9eae788`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.cliente_domicilio.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(resultado, '');`.

### `venta.cliente_elimina(_id_empleado bigint, _id_cliente bigint)`
- Fuente S3 fila 127; MD5 `181bd060188d10ca8b167f14f66fe1f4`; retorno `void`; lenguaje sql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.cliente_moneda.
- Escrituras directas detectadas: DELETE FROM public.cliente; DELETE FROM public.cliente_moneda.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.

### `venta.del_producto(_id_doc_venta_detalle bigint)`
- Fuente S3 fila 128; MD5 `014a3026f69f06bfec29fa4af51cf7ca`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_impuesto, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.inv_producto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_detalle_delete [esquema/firma por resolver]; sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return json_build_object(`.

### `venta.encabezado_insert(_id_doc_tipo bigint, _id_cliente bigint, _id_cliente_contacto bigint, _id_cliente_domicilio bigint, _fecha date, _dias bigint, _observaciones character varying, _referencia character varying, _ordencompra character varying, _id_rh_empleado bigint, _id_doc_cobro bigint, _id_sat_usocfdi bigint, _id_doc_venta_metodopago bigint, _id_fin_moneda bigint, _id_crm_proyecto bigint, _tc_general numeric)`
- Fuente S3 fila 129; MD5 `9d2242a594bd06cdf8005b0152f3f196`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_venta_encabezado, public.doc_venta_encabezado_extra.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_encabezado; INSERT INTO public.doc_venta_encabezado_extra; UPDATE public.consecutivos.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _id;`.

### `venta.encabezado_insert(_id_doc_tipo bigint, _id_cliente bigint, _id_cliente_contacto bigint, _id_cliente_domicilio bigint, _fecha date, _dias bigint, _observaciones character varying, _referencia character varying, _ordencompra character varying, _id_rh_empleado bigint, _id_doc_cobro bigint, _id_sat_usocfdi bigint, _id_doc_venta_metodopago bigint, _id_fin_moneda bigint, _tc_general numeric)`
- Fuente S3 fila 130; MD5 `2a7097934b97e211324dfef1c321b9a0`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_venta_encabezado, public.doc_venta_encabezado_extra.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_encabezado; INSERT INTO public.doc_venta_encabezado_extra; UPDATE public.consecutivos.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return _id;`.

### `venta.get_cajeros(_id_rh_empleado bigint, _id_doc_caja bigint)`
- Fuente S3 fila 131; MD5 `b6b81fdbf438de741e85ce7d30c388f3`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_caja_empleado, public.rh_empleado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(respuesta, '');`.

### `venta.get_clasificacion(_id_rh_empleado bigint, _id_cliente_clasifica bigint)`
- Fuente S3 fila 132; MD5 `b76260e0dedd953f769b7f696ce315e3`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente_clasifica, public.cliente_clasifica_precio, public.inv_precio.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(respuesta, '');`.

### `venta.get_cliente(p_id_rh_empleado bigint, p_id_cliente bigint)`
- Fuente S3 fila 133; MD5 `a6b48d65157890cf3ed060ef0a7949e6`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.cliente_potencial, public.con_catalogo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return resultado;`.

### `venta.get_cliente_comercial(p_id_cliente bigint, p_fecha_inicial date, p_fecha_final date, p_id_doc_tipo bigint, p_id_producto bigint, p_id_estatus bigint, p_todo boolean, p_limite integer, p_offset integer)`
- Fuente S3 fila 134; MD5 `19a5a6050f72f1ce74a1aa9ec774e72c`; retorno `json`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.cliente, public.doc_estatus, public.doc_tipo, public.doc_venta_detalle, public.doc_venta_encabezado, public.doc_venta_estatus, public.fin_moneda, public.fin_programacion_cobros, public.inv_producto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: array_a_registro [esquema/firma por resolver]; sp_doc_venta_encabezado_saldo [esquema/firma por resolver]; sum [esquema/firma por resolver].
- IDs cfg_documento candidatos: 320.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `venta.get_cliente_contrato_plantillas()`
- Fuente S3 fila 135; MD5 `ce1a260917a674c001c4c5777dbd1c0c`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.cliente_contrato.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `venta.get_cliente_contratos(p_id_cliente bigint)`
- Fuente S3 fila 136; MD5 `6cc9115e73e682f2c2c28a747372ef35`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.cliente_contrato, public.cliente_contrato_cliente, venta.cliente_contrato_emision, venta.cliente_contrato_evidencia.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `venta.get_clientes(_id_rh_empleado bigint, _referencia character varying)`
- Fuente S3 fila 137; MD5 `292a71bc70c1e12b8045c62f9968c778`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.cliente_clasifica, public.cliente_estatus, public.doc_tipo, public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: public._fn_color_contraste.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return json_build_object(`.

### `venta.get_comentarios(_id_rh_empleado bigint, _id_doc_venta_encabezado bigint)`
- Fuente S3 fila 138; MD5 `c6ca1a9c954832b546038437595df219`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_comentario, public.rh_empleado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(respuesta, '');`.

### `venta.get_contacto(_id_rh_empleado bigint, _id bigint)`
- Fuente S3 fila 139; MD5 `bac12caa86e1c742f19a4375bd0dcbae`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_caja.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(respuesta, '');`.

### `venta.get_contrato_plantillas_catalogo(p_id bigint)`
- Fuente S3 fila 140; MD5 `2f422be16b49b67701dc30e91b277f95`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.cliente_contrato, public.cliente_contrato_cliente.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `venta.get_contrato_variables(p_id_cliente_contrato bigint)`
- Fuente S3 fila 141; MD5 `8ada13d2240c1460508f400cb4d0c889`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.cliente_contacto, public.cliente_contrato, public.cliente_contrato_cliente, public.cliente_convenio, public.cliente_domicilio, public.colonia, public.inv_precio_producto_cliente, public.periodo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: public.cantidadconletra_moneda; sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `venta.get_contrato_variables(p_id_doc_venta_encabezado bigint, p_id_cliente_contrato bigint)`
- Fuente S3 fila 142; MD5 `28db64351684fec08ed9842217c4cef2`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.cliente_contacto, public.cliente_contrato, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.periodo, public.tal_equipo, public.tal_equipo_clasifica, venta.doc_venta_equipo_mantenimiento.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: public.cantidadconletra_moneda; sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `venta.get_contrato_variables(p_id_doc_venta_encabezado bigint, p_id_cliente_contrato bigint, p_incluir_calendario_pagos boolean)`
- Fuente S3 fila 143; MD5 `b6e00b026aaee427eb4ace0367285e11`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: venta.doc_venta_mantenimiento_pago.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `venta.get_cortes(_id_rh_empleado bigint, _fecha_inicial date, _fecha_final date)`
- Fuente S3 fila 144; MD5 `9c8a91c286558d5803d565d62b23e11d`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.doc_caja, public.doc_caja_empleado, public.doc_corte_caja, public.doc_estatus, public.rh_empleado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: array_a_registro [esquema/firma por resolver].
- IDs cfg_documento candidatos: 39.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if (`; `return coalesce(respuesta, '');`.

### `venta.get_cortes_detalle(_id_rh_empleado bigint, _doc_corte_caja bigint)`
- Fuente S3 fila 145; MD5 `831e8d3bad5b5c0437b7d057b144fdb6`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_cobro, public.doc_corte, public.doc_corte_caja, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.inv_producto, public.inv_producto_codigo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return json_build_object(`.

### `venta.get_cortes_documento(_id_rh_empleado bigint, _doc_corte_caja bigint, _id_doc_cobro bigint)`
- Fuente S3 fila 146; MD5 `b99aaf862b9a490e5d10cd8e1f0b613e`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_cobro, public.doc_corte, public.doc_tipo, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return json_build_object(`.

### `venta.get_cortes_parametros(_id_rh_empleado bigint)`
- Fuente S3 fila 147; MD5 `69423b094ef5086435b70bdd76c8fcdd`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.rh_empleado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: array_a_registro [esquema/firma por resolver].
- IDs cfg_documento candidatos: 1.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(variable, '');`.

### `venta.get_detalle_v10(_id_doc_venta_encabezado bigint, micursor refcursor)`
- Fuente S3 fila 148; MD5 `31283263e5092287906181ecbe58b11c`; retorno `refcursor`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_impuesto, public.doc_venta_detalle, public.doc_venta_detalle_concepto, public.doc_venta_detalle_etiqueta, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.inv_producto, public.producto_unidad_equivale_detalle, public.ren_equipo, public.sat_claveprodserv, public.tal_equipo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: public.stp_venta_detalle_propiedades; sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _id_doc_tipo in(1015) then`; `elseif _id_doc_tipo in(1017) then`; `return micursor;`.

### `venta.get_detalles(_id_rh_empleado bigint, _id_doc_venta_encabezado bigint)`
- Fuente S3 fila 149; MD5 `a6e918542f379d430c2969657ef0efce`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: public.sp_doc_venta_detalle_impuesto_select; public.sp_doc_venta_encabezado_select_subtotal; public.sp_doc_venta_encabezado_total_select; public.stp_venta_detalle.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return json_build_object(`.

### `venta.get_devolucion_detalle(_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 150; MD5 `c5d5eff6a1e5fe675353ca59abd01cc1`; retorno `TABLE(id bigint, id_ingrediente bigint, cantidad numeric, codigo character varying, modelo character varying, descripcion character varying, cant numeric, componente character varying)`; lenguaje sql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_detalle_agrupa, public.doc_venta_detalle_concepto, public.inv_ingrediente_detalle, public.inv_ingrediente_encabezado, public.inv_producto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `venta.get_devolucion_detalles(_id_rh_empleado bigint, _id_doc_venta_encabezado bigint, _id_doc_venta_detalle bigint)`
- Fuente S3 fila 151; MD5 `f249ddd0a9992d98e3595104f6e254cb`; retorno `TABLE(id bigint, cantidad numeric, descripcion character varying, serie character varying, lote character varying, pedimento character varying, "Fecha Caducidad" date, "Fecha Fabricacion" date, "Fecha Pedimento" date)`; lenguaje sql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_detalle_propiedad, public.inv_producto, public.inv_stock_auxiliar.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `venta.get_devoluciones(_fecha_inicial date, _fecha_final date, _id_doc_tipo bigint, _id_doc_estatus bigint, _descripcion character varying)`
- Fuente S3 fila 152; MD5 `ab19f2c73497e7be95b4d69b86521646`; retorno `TABLE(id bigint, fecha date, folios character varying, referencia character varying, nombres character varying, domicilios character varying, moneda character varying, total numeric)`; lenguaje sql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.cliente, public.cliente_domicilio, public.doc_estatus, public.doc_tipo, public.doc_venta_encabezado, public.doc_venta_encabezado_extra, public.fin_moneda.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: array_a_registro [esquema/firma por resolver]; sp_doc_venta_encabezado_total_select [esquema/firma por resolver].
- IDs cfg_documento candidatos: 21.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `venta.get_documento(_id_rh_empleado bigint, _id bigint)`
- Fuente S3 fila 153; MD5 `d14ee4dcb37203c4bc6f960985df3425`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.cliente_contacto, public.cliente_domicilio, public.crm_proyecto, public.doc_cobro, public.doc_estatus, public.doc_estatus_tipo, public.doc_permiso, public.doc_tipo, public.doc_venta_encabezado, public.doc_venta_encabezado_extra, public.doc_venta_encabezado_sat, public.fin_moneda, public.rh_empleado, public.rh_empleado_doc_estatus_visible, public.rh_empleado_privilegio.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: public.sp_doc_venta_detalle_impuesto_select; public.sp_doc_venta_encabezado_select_subtotal; public.sp_doc_venta_encabezado_total_select.
- Alertas: excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if coalesce(docomento.id_doc_tipo, -1) < 0 then`; `return false;`; `if coalesce(docomento.id_doc_estatus, -1) < 0 then`; `if privilegiodepartamento then`; `if coalesce((`; `if privilegiopropio then`; `return json_build_object(`.

### `venta.get_documento_mantenimiento(p_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 154; MD5 `f8dbb34ccdbe939356110f1a3bb6f6a3`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.cliente_contrato, public.doc_venta_encabezado, public.tal_equipo, public.tal_equipo_clasifica, venta.doc_venta_contrato, venta.doc_venta_equipo_mantenimiento, venta.doc_venta_mantenimiento_pago.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `venta.get_documento_mostrador(_id_rh_empleado bigint, _id_doc_venta_encabezado bigint)`
- Fuente S3 fila 155; MD5 `c802b4e9a110e2fd08402b5bcbcddb7d`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.cliente_contacto, public.doc_impuesto, public.doc_venta_descuento, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.inv_producto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return json_build_object(`.

### `venta.get_documentos(_id_rh_empleado bigint)`
- Fuente S3 fila 156; MD5 `3ec297f30a6359985d06b44910957ea1`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_permiso, public.doc_tipo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(respuesta, ''::jsonb);`.

### `venta.get_encabezado_subtotal_aceptado(p_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 157; MD5 `c42b41a45fba15e072cd8f5cc78df781`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(round(v_subtotal, 2) - round(v_descuento, 2), 0) ;`.

### `venta.get_estatus(_id_rh_empleado bigint, _id_doc_tipo bigint)`
- Fuente S3 fila 158; MD5 `d607537619eed459ff2a5bcbde6f8127`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_estatus, public.rh_empleado_doc_estatus_visible.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(respuesta, ''::jsonb);`.

### `venta.get_extra(_id_rh_empleado bigint, _id_doc_venta_encabezado bigint)`
- Fuente S3 fila 159; MD5 `38cbb01042ad3fb3270876bea2f7e7fc`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_encabezado, public.doc_venta_encabezado_extra.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(resultado, ''::jsonb);`.

### `venta.get_extra_documentos(_id_empleado bigint, _id bigint)`
- Fuente S3 fila 160; MD5 `6638836b6d57b9242162ec021f3d83ce`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_tipo, public.doc_venta_encabezado, public.doc_venta_encabezado_extra, public.doc_venta_encabezado_extra_relacion, public.doc_venta_encabezado_sat, public.sat_tipo_relacion.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: public.sp_doc_venta_encabezado_total_select.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(resultado, ''::jsonb);`.

### `venta.get_extra_documentos_aplicados(_id_rh_empleado bigint, _id bigint)`
- Fuente S3 fila 161; MD5 `3b349b8484f7b79a0321fe3ed5ff3522`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.doc_tipo, public.doc_venta_encabezado, public.doc_venta_encabezado_sat.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: array_a_registro [esquema/firma por resolver]; sp_doc_venta_encabezado_total_select [esquema/firma por resolver].
- IDs cfg_documento candidatos: 320.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(respuesta, ''::jsonb);`.

### `venta.get_listado(_id_rh_empleado bigint, _fecha_inicial date, _fecha_final date, _id_doc_tipo bigint, _id_doc_estatus bigint, _referencia character varying)`
- Fuente S3 fila 162; MD5 `abd04e1f30e3552e66a85e8549d55a92`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.cliente_contacto, public.crm_proyecto, public.doc_estatus, public.doc_tipo, public.doc_venta_comentario, public.doc_venta_comentario_notificado, public.doc_venta_encabezado, public.doc_venta_encabezado_extra, public.doc_venta_encabezado_sat, public.fin_moneda, public.rh_empleado_doc_estatus_visible.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: public._fn_color_contraste; public.sp_doc_venta_encabezado_impuesto; public.sp_doc_venta_encabezado_select_subtotal; public.sp_doc_venta_encabezado_total_select; sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return json_build_object(`.

### `venta.get_listado_v11(_id_rh_empleado bigint, _fecha_inicial date, _fecha_final date, _id_doc_tipo bigint, _descripcion character varying, _id_doc_estatus bigint, por_afectacion boolean, micursor refcursor)`
- Fuente S3 fila 163; MD5 `45aa1da57459c087e0eef5921c667f67`; retorno `refcursor`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.cliente, public.cliente_contacto, public.con_poliza_encabezado, public.con_poliza_tipo, public.crm_proyecto, public.doc_estatus, public.doc_tipo, public.doc_venta_encabezado, public.doc_venta_encabezado_extra, public.doc_venta_encabezado_extra_relacion, public.doc_venta_encabezado_sat, public.fin_moneda, public.fin_movimiento_venta_referencia, public.rh_empleado, public.rh_empleado_doc_estatus_visible.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: public._fn_color_contraste; sp_doc_venta_detalle_impuesto_retencion [esquema/firma por resolver]; sp_doc_venta_encabezado_saldo [esquema/firma por resolver]; sp_doc_venta_encabezado_select_descuento [esquema/firma por resolver]; sp_doc_venta_encabezado_select_descuento_detalle_2 [esquema/firma por resolver]; sp_doc_venta_encabezado_select_importe [esquema/firma por resolver]; sp_doc_venta_encabezado_total_select [esquema/firma por resolver].
- IDs cfg_documento candidatos: 300.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _id_doc_tipo = 1032 then`; `if _id_doc_tipo != 1032 then`; `return micursor;`.

### `venta.get_precio(p_id_doc_venta_encabezado bigint, p_id_inv_producto bigint, p_id_inv_precio bigint, p_cantidad numeric)`
- Fuente S3 fila 164; MD5 `00c8b658f4ca1b3b01cfec0a72fd35d5`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.cliente, public.doc_estatus_tipo, public.doc_tipo, public.doc_venta_encabezado, public.fin_moneda, public.inv_precio_producto, public.inv_precio_producto_cliente, public.inv_producto, public.inv_producto_codigo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: _exec_formula [esquema/firma por resolver]; sp_precio_tipo_cambio [esquema/firma por resolver].
- IDs cfg_documento candidatos: 289.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if v_precio is null then`; `return round(coalesce(v_precio, 0.0), 4);`.

### `venta.get_precio_info(_id_doc_venta_encabezado bigint, _id_inv_producto bigint, _id_inv_precio_producto bigint)`
- Fuente S3 fila 165; MD5 `d44ec65930912ace9ff0b7dc8b06d1de`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.inv_producto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sp_precio_cliente [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(respuesta, '');`.

### `venta.get_registro(_id_rh_empleado bigint, _id_detalle bigint)`
- Fuente S3 fila 166; MD5 `8bdc1aa51056031de3e1c95fca3f6f50`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(resultado, ''::jsonb);`.

### `venta.get_seguimiento(_id_rh_empleado bigint, _id_doc_tipo bigint, _descripcion character varying)`
- Fuente S3 fila 167; MD5 `39c867432235532d2b0fc2ae319e4a11`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.cliente, public.cliente_contacto, public.doc_estatus, public.doc_tipo, public.doc_venta_encabezado, public.doc_venta_encabezado_extra, public.doc_venta_estatus, public.fin_moneda, public.fin_movimiento_venta_referencia, public.rh_empleado, public.rh_empleado_doc_estatus_visible, public.rh_empleado_privilegio.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: array_a_registro [esquema/firma por resolver]; sp_doc_venta_detalle_impuesto_retencion [esquema/firma por resolver]; sp_doc_venta_encabezado_saldo [esquema/firma por resolver]; sp_doc_venta_encabezado_select_descuento [esquema/firma por resolver]; sp_doc_venta_encabezado_select_descuento_detalle_2 [esquema/firma por resolver]; sp_doc_venta_encabezado_select_importe [esquema/firma por resolver]; sp_doc_venta_encabezado_total_select [esquema/firma por resolver].
- IDs cfg_documento candidatos: 300, 397, 398.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return json_build_object(`.

### `venta.get_sucursal(_id_rh_empleado bigint, _id bigint)`
- Fuente S3 fila 168; MD5 `263c7fcf02238324b506fe76a9d95234`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cliente_domicilio, public.colonia, public.estado, public.municipio.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(resultado, ''::jsonb);`.

### `venta.get_variable(_id_rh_empleado bigint, _id bigint)`
- Fuente S3 fila 169; MD5 `becc104d1dc0055857d6a95f2ca18b76`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_variable.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(respuesta, '');`.

### `venta.get_variable_listado(_id_rh_empleado bigint, _id_doc_tipo bigint, _referencia character varying)`
- Fuente S3 fila 170; MD5 `fdaa9f61d8cd78375c3ae6b13cd81761`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_tipo, public.doc_venta_variable.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(respuesta, '');`.

### `venta.get_variables(_id_rh_empleado bigint, _id bigint)`
- Fuente S3 fila 171; MD5 `7277064f3e005425c4556f6dfec41eda`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_encabezado, public.doc_venta_encabezado_var, public.doc_venta_variable.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(respuesta, ''::jsonb);`.

### `venta.get_variables_listado(_id_rh_empleado bigint)`
- Fuente S3 fila 172; MD5 `2f94edf7ca34adf98df0233084d21719`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_tipo, public.doc_venta_variable.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(respuesta, '');`.

### `venta.get_vendedores(_id_empleado bigint, _id_empleado_doc_venta bigint)`
- Fuente S3 fila 173; MD5 `85fbc2b58066cb03548ca61b6cb878f9`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.rh_departamento, public.rh_empleado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: array_to_row [esquema/firma por resolver].
- IDs cfg_documento candidatos: 1.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(resultado, '');`.

### `venta.get_venta_v10(_id_rh_empleado bigint, _id bigint)`
- Fuente S3 fila 174; MD5 `6f8446a2b75264f06946dcf35878623c`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.clb_membresia, public.cliente, public.cliente_banco, public.cliente_contacto, public.cliente_domicilio, public.con_poliza_encabezado, public.con_poliza_tipo, public.crm_proyecto, public.doc_cobro, public.doc_estatus, public.doc_estatus_tipo, public.doc_permiso, public.doc_tipo, public.doc_tipo_saldo, public.doc_venta_encabezado, public.doc_venta_encabezado_extra, public.doc_venta_encabezado_sat, public.doc_venta_extra, public.estado, public.fin_banco_catalogo, public.fin_moneda, public.hos_admision, public.hos_paciente, public.inv_saldo_tipo, public.municipio, public.pais, public.pe_alumno, public.rh_empleado, public.rh_empleado_doc_estatus, public.rh_empleado_doc_estatus_visible, public.rh_empleado_privilegio.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: public.sp_doc_venta_detalle_impuesto_select; public.sp_doc_venta_encabezado_select_subtotal; public.sp_doc_venta_encabezado_total_select.
- Alertas: excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if coalesce(docomento.id_doc_tipo, -1) < 0 then`; `return false;`; `if coalesce(docomento.id_doc_estatus, -1) < 0 then`; `if privilegiodepartamento then`; `if coalesce((`; `if privilegiopropio then`; `return respuesta;`.

### `venta.get_venta_v11(_id_rh_empleado bigint, _id bigint)`
- Fuente S3 fila 175; MD5 `53378022f384f1250aed345a7c7f29ad`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.clb_membresia, public.cliente, public.cliente_banco, public.cliente_contacto, public.cliente_domicilio, public.con_poliza_encabezado, public.con_poliza_tipo, public.crm_proyecto, public.doc_cobro, public.doc_estatus, public.doc_estatus_tipo, public.doc_permiso, public.doc_tipo, public.doc_tipo_saldo, public.doc_venta_encabezado, public.doc_venta_encabezado_extra, public.doc_venta_encabezado_sat, public.doc_venta_extra, public.estado, public.fin_banco_catalogo, public.fin_moneda, public.hos_admision, public.hos_paciente, public.inv_saldo_tipo, public.municipio, public.pais, public.pe_alumno, public.rh_empleado, public.rh_empleado_doc_estatus, public.rh_empleado_doc_estatus_visible, public.rh_empleado_privilegio.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: public.sp_doc_venta_detalle_impuesto_select; public.sp_doc_venta_encabezado_select_subtotal; public.sp_doc_venta_encabezado_total_select.
- Alertas: excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if coalesce(docomento.id_doc_tipo, -1) < 0 then`; `return false;`; `if coalesce(docomento.id_doc_estatus, -1) < 0 then`; `if privilegiodepartamento then`; `if coalesce((`; `if privilegiopropio then`; `return respuesta;`.

### `venta.get_venta_v11_01(_id_rh_empleado bigint, _id bigint)`
- Fuente S3 fila 176; MD5 `915e4a1789d281d392caa6b655ea39b1`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.clb_membresia, public.cliente, public.cliente_banco, public.cliente_contacto, public.cliente_domicilio, public.con_poliza_encabezado, public.con_poliza_tipo, public.crm_proyecto, public.doc_cobro, public.doc_estatus, public.doc_estatus_tipo, public.doc_permiso, public.doc_tipo, public.doc_tipo_saldo, public.doc_venta_encabezado, public.doc_venta_encabezado_extra, public.doc_venta_encabezado_sat, public.doc_venta_extra, public.estado, public.fin_banco_catalogo, public.fin_moneda, public.hos_admision, public.hos_paciente, public.inv_saldo_tipo, public.municipio, public.pais, public.pe_alumno, public.rh_empleado, public.rh_empleado_doc_estatus, public.rh_empleado_doc_estatus_visible, public.rh_empleado_privilegio.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: public.sp_doc_venta_detalle_impuesto_select; public.sp_doc_venta_encabezado_select_subtotal; public.sp_doc_venta_encabezado_total_select.
- Alertas: excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if coalesce(docomento.id_doc_tipo, -1) < 0 then`; `return false;`; `if coalesce(docomento.id_doc_estatus, -1) < 0 then`; `if privilegiodepartamento then`; `if coalesce((`; `if privilegiopropio then`; `return respuesta;`.

### `venta.lst_doc_venta_encabezado_leyenda(_id_empleado bigint, _id_doc_venta_encabezado bigint)`
- Fuente S3 fila 177; MD5 `da93c9c6c2f1c3cfccc486664c75732a`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_encabezado_leyenda.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(resultado, '');`.

### `venta.lst_doc_venta_encabezado_leyenda_individual(_id_rh_empleado bigint, _id bigint)`
- Fuente S3 fila 178; MD5 `a547e810a9b841788e8bc5d7585a640c`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_encabezado_leyenda.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return resultado;`.

### `venta.prueba()`
- Fuente S3 fila 179; MD5 `7e1a3a1fd9fc3b5e48cc548469e56ef5`; retorno `character varying`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return '';`.

### `venta.set_cfdi_xml()`
- Fuente S3 fila 180; MD5 `f487596fea201a1c8d50bca19056fdae`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.conf_empresa_imagen.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: xslt_process [esquema/firma por resolver].
- Alertas: trigger/NEW/OLD; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if xslt_cfdi is null then`; `if xslt_tfd is null then`; `new.uuid := replace(v_uuid, '', '');`; `new.fechatimbrado := v_fechatimbrado;`; `new.rfc_proveedor := replace(v_rfcprov, '', '');`; `new.version := replace(v_version, '', '');`; `new.cadena := v_cadena;`; `new.cadenasat := v_cadenasat;`.

### `venta.set_convierte(numerousuario bigint, _id_doc_venta_encabezado bigint, _id_doc_tipo bigint)`
- Fuente S3 fila 181; MD5 `a25e447be6c51f4575d4a84ef2b1197e`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Revisar regla de negocio §4.1; confirmar sobrecarga y rama exacta.
- Objetos de catálogo referidos: public.cfg_documento, public.consecutivos, public.doc_compra_detalle, public.doc_compra_encabezado, public.doc_estatus_tipo, public.doc_relacion, public.doc_tipo, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_detalle_ingrediente, public.doc_venta_detalle_propiedad, public.doc_venta_detalle_relacion, public.doc_venta_encabezado, public.doc_venta_estatus, public.inv_producto, public.inv_producto_codigo, public.inv_stock.
- Escrituras directas detectadas: DELETE FROM public.doc_venta_detalle_impuesto; INSERT INTO public.doc_compra_encabezado; INSERT INTO public.doc_relacion; INSERT INTO public.doc_venta_detalle_impuesto; INSERT INTO public.doc_venta_detalle_ingrediente; INSERT INTO public.doc_venta_detalle_propiedad; INSERT INTO public.doc_venta_detalle_relacion; INSERT INTO public.doc_venta_encabezado; INSERT INTO public.doc_venta_estatus; UPDATE public.consecutivos; UPDATE public.doc_compra_detalle; UPDATE public.doc_compra_encabezado; UPDATE public.doc_venta_detalle; UPDATE public.doc_venta_encabezado.
- Dependencias candidatas: public.sp_doc_compra_descuento_insert; public.sp_doc_compra_detalle_insert; public.sp_doc_venta_descuento_insert; public.sp_doc_venta_detalle_insert; sum [esquema/firma por resolver].
- IDs cfg_documento candidatos: 14, 17, 204.
- Alertas: DML/DDL sobre objetos de catálogo; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _numeromodulo = 18 then`; `if _id_doc_tipo = 1041 and (registro.cantidad - coalesce(cantidadentregada, 0)) <= 0 then`; `if _id_doc_tipo = 1041 then`; `if (least(registro.existencia, registro.cantidad - coalesce(cantidadentregada, 0))) > 0 then`; `if _id_doc_tipo = 1041 and v_cantidad_total = 0 then`; `return _id_doc_venta_destino;`; `if _numeromodulo = 22 then`.

### `venta.set_detalle(_id_doc_venta_encabezado bigint, _codigo_inv_producto character varying, _cantidad numeric, _descuento numeric, _precio numeric, _descripcion character varying, _id_inv_producto_extra bigint, _id_inv_ingrediente_encabezado bigint, _observacionesingrediente character varying)`
- Fuente S3 fila 182; MD5 `9b0da3e6703f31b83fbf313e986f94f2`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_venta_detalle, public.doc_venta_detalle_agrupa, public.doc_venta_detalle_componente, public.doc_venta_detalle_ingrediente, public.doc_venta_encabezado, public.hos_admision, public.inv_ingrediente_detalle, public.inv_ingrediente_encabezado, public.inv_producto, public.inv_producto_codigo, public.rh_empleado.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle; INSERT INTO public.doc_venta_detalle_agrupa; INSERT INTO public.doc_venta_detalle_componente; INSERT INTO public.doc_venta_detalle_ingrediente; UPDATE public.consecutivos.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_insert [esquema/firma por resolver]; sp_precio_cliente [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if producto.id_inv_producto_tipo = 5 then`; `if found then`; `perform (select sp_doc_venta_detalle_impuesto_insert(_id));`; `if coalesce(numerogrupo, -1) > 0 then`; `if producto.id_inv_producto_tipo = 9 then`; `perform (select sp_doc_venta_detalle_impuesto_insert(_id + ingredientes.consecutivo));`; `if producto.id_inv_producto_tipo not in(5,9) then`; `if producto.id_inv_producto_tipo = 4 and coalesce(_id_inv_ingrediente_encabezado, -1) > 0 then`.

### `venta.set_detalle(_id_doc_venta_encabezado bigint, _id_inv_producto bigint, _cantidad numeric, _descuento numeric, _precio numeric)`
- Fuente S3 fila 183; MD5 `5d2a0ea49e2c8fa6b29364a462f91b02`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_venta_detalle, public.inv_producto, public.inv_producto_codigo.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle; UPDATE public.consecutivos.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_insert [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if found then`; `perform (select sp_doc_venta_detalle_impuesto_insert(_id));`; `return coalesce(_id, -1);`.

### `venta.set_detalle(_id_doc_venta_encabezado bigint, _id_inv_producto bigint, _descripcion character varying, _codigo character varying, _cantidad numeric, _descuento numeric, _precio numeric)`
- Fuente S3 fila 184; MD5 `019f7a59f3b10e2d26f13292da9d808b`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_venta_detalle.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle; UPDATE public.consecutivos.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_insert [esquema/firma por resolver].
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if found then`; `perform (select sp_doc_venta_detalle_impuesto_insert(_id));`; `return coalesce(_id, -1);`.

### `venta.set_detalle_memoria(_id_doc_venta_encabezado bigint, _contenido text)`
- Fuente S3 fila 185; MD5 `ad321fff1d0f58d341663677398d5fb5`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.consecutivos, public.doc_venta_detalle, public.doc_venta_encabezado, public.inv_producto, public.inv_producto_codigo, public.rh_empleado.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle; UPDATE public.consecutivos.
- Dependencias candidatas: sp_doc_venta_detalle_impuesto_insert [esquema/firma por resolver].
- IDs cfg_documento candidatos: 241.
- Alertas: DML/DDL sobre objetos de catálogo; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if found then`; `perform (select sp_doc_venta_detalle_impuesto_insert(_id));`; `return _id_doc_venta_encabezado;`.

### `venta.set_devolucion(numerousuario bigint, numeroorigen bigint, _id_doc_tipo bigint)`
- Fuente S3 fila 186; MD5 `7825d62e83d800e5c1ac6c612fe40a7c`; retorno `numeric`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.consecutivos, public.doc_relacion, public.doc_tipo, public.doc_venta_detalle, public.doc_venta_detalle_componente, public.doc_venta_detalle_ingrediente, public.doc_venta_detalle_propiedad, public.doc_venta_encabezado, public.inv_stock_auxiliar.
- Escrituras directas detectadas: INSERT INTO public.doc_relacion; INSERT INTO public.doc_venta_detalle_componente; INSERT INTO public.doc_venta_detalle_ingrediente; INSERT INTO public.doc_venta_detalle_propiedad; INSERT INTO public.doc_venta_encabezado; UPDATE public.consecutivos; UPDATE public.doc_venta_detalle; UPDATE public.doc_venta_encabezado.
- Dependencias candidatas: public.sp_doc_venta_detalle_insert.
- IDs cfg_documento candidatos: 17.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return numerodestino;`.

### `venta.set_producto(_id_doc_venta_encabezado bigint, _id_inv_producto bigint, _cantidad numeric, _descuento numeric, _precio numeric, _descripcion character varying)`
- Fuente S3 fila 187; MD5 `5bdc67a52ab87c238be8746ed0e2d6b7`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.consecutivos, public.doc_venta_detalle, public.inv_producto_codigo.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_detalle; UPDATE public.consecutivos.
- Dependencias candidatas: public.sp_doc_venta_detalle_impuesto_insert.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `perform (select public.sp_doc_venta_detalle_impuesto_insert(_id));`; `return _id;`.

### `venta.set_producto(_id_doc_venta_encabezado bigint, _id_inv_producto bigint, _cantidad numeric, _precio numeric)`
- Fuente S3 fila 188; MD5 `2f6f415d078e9643b8bfcb44d11aa620`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.cliente_domicilio, public.consecutivos, public.doc_impuesto, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.inv_producto.
- Escrituras directas detectadas: INSERT INTO public.doc_venta_encabezado; UPDATE public.consecutivos.
- Dependencias candidatas: sp_doc_venta_encabezado_total_select [esquema/firma por resolver]; sum [esquema/firma por resolver]; venta.set_detalle.
- IDs cfg_documento candidatos: 226, 300.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if _id_doc_venta_encabezado < 0 then`; `return json_build_object(`.

### `venta.tpv_clasificaciones(_id_rh_empleado bigint, _id_padre bigint)`
- Fuente S3 fila 189; MD5 `70bd75c5c7e152c639a99bd2b61b5730`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.inv_catalogo, public.rh_empleado_inv_catalogo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(resultado, '');`.

### `venta.tpv_productos(_id_rh_empleado bigint, _id_inv_catalogo bigint, _id_inv_almacen bigint, _referencia character varying)`
- Fuente S3 fila 190; MD5 `90cde86f9ccf6515cc291d3095107c03`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.doc_impuesto, public.inv_almacen, public.inv_impuesto_venta, public.inv_precio_producto, public.inv_producto, public.inv_producto_catalogo, public.inv_producto_codigo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- IDs cfg_documento candidatos: 3.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(resultado, '');`.

### `venta.variable(_id bigint)`
- Fuente S3 fila 191; MD5 `a521f378442a7ca03eefdf90e440abe9`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_compra_variable.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(respuesta, '');`.

### `ventas.ctec_doc_venta_detalle_impuesto_marcar_revision()`
- Fuente S3 fila 192; MD5 `e49ba878c68145d2f67d3ffd116e76de`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_propuesta, public.doc_venta_propuesta_version.
- Escrituras directas detectadas: UPDATE public.doc_venta_propuesta.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo; trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if tg_op = '' then`; `return old;`; `return new;`.

### `ventas.ctec_doc_venta_detalle_marcar_revision()`
- Fuente S3 fila 193; MD5 `d25486559fcc79a239596c65602b2a7b`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_propuesta, public.doc_venta_propuesta_version.
- Escrituras directas detectadas: UPDATE public.doc_venta_propuesta.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo; trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if tg_op = ''`; `if tg_op = '' then`; `return old;`; `return new;`.

### `ventas.ctec_doc_venta_detalle_propuesta_validar()`
- Fuente S3 fila 194; MD5 `88750b4fd7833fb48a80a97b575eed90`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_propuesta.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if not exists (`; `return new;`.

### `ventas.ctec_doc_venta_encabezado_marcar_revision()`
- Fuente S3 fila 195; MD5 `980dcf08fee2c9e48a44c8db26317807`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_propuesta, public.doc_venta_propuesta_version.
- Escrituras directas detectadas: UPDATE public.doc_venta_propuesta.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo; trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return new;`.

### `ventas.ctec_doc_venta_propuesta_archivo_inmutable()`
- Fuente S3 fila 196; MD5 `934f5b31560d6540a39bf3a39d4bc527`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if old.id_doc_venta_propuesta_version is not null`; `if tg_op = ''`; `return new;`; `if tg_op = '' then`; `return old;`.

### `ventas.ctec_doc_venta_propuesta_archivo_validar()`
- Fuente S3 fila 197; MD5 `2d789941dafe9f55a785e9ed5c639ae1`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_propuesta, public.doc_venta_propuesta_version.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if new.id_doc_venta_detalle is not null`; `if new.id_doc_venta_propuesta_version is not null`; `return new;`.

### `ventas.ctec_doc_venta_propuesta_archivo_validar_ubicacion()`
- Fuente S3 fila 198; MD5 `98757b34d503c69657ba490d9dda29c2`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_propuesta, public.doc_venta_propuesta_seccion.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if num_nonnulls(`; `if new.id_doc_venta_propuesta_seccion is not null`; `if new.id_doc_venta_detalle is not null`; `if new.tipo = ''`; `new.pie_imagen := nullif(trim(coalesce(new.pie_imagen, '')), '');`; `return new;`.

### `ventas.ctec_doc_venta_propuesta_archivos(p_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 199; MD5 `85bcb0cd8e0787ff0cf37014c5ac9136`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_propuesta, public.doc_venta_propuesta_archivo, public.doc_venta_propuesta_seccion.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `ventas.ctec_doc_venta_propuesta_emitir_validar(p_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 200; MD5 `0bbcd5fff7a244a99143413ad071efc2`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_propuesta, public.doc_venta_propuesta_condicion_pago.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver]; ventas.ctec_doc_venta_propuesta_reporte_configuracion; ventas.ctec_doc_venta_propuesta_validar.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `ventas.ctec_doc_venta_propuesta_especificacion_marcar_revision()`
- Fuente S3 fila 201; MD5 `5c6d1df00315b1966dbf263705d8a4b3`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle_propuesta, public.doc_venta_propuesta, public.doc_venta_propuesta_version.
- Escrituras directas detectadas: UPDATE public.doc_venta_propuesta.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo; trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if tg_op = '' then`; `return old;`; `return new;`.

### `ventas.ctec_doc_venta_propuesta_hijo_marcar_revision()`
- Fuente S3 fila 202; MD5 `36c063adee1365124d25d59909dd8090`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_propuesta, public.doc_venta_propuesta_version.
- Escrituras directas detectadas: UPDATE public.doc_venta_propuesta.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo; trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if tg_op = '' and to_jsonb(old) = to_jsonb(new) then`; `return new;`; `if tg_table_name = ''`; `if tg_op = '' then`; `return old;`.

### `ventas.ctec_doc_venta_propuesta_marcar_revision()`
- Fuente S3 fila 203; MD5 `1d569f2e5e3c195cec820184b6307dc3`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_propuesta_version.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if row(`; `new.requiere_nueva_revision := true;`; `return new;`.

### `ventas.ctec_doc_venta_propuesta_obtener(p_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 204; MD5 `191a4eb340c7f5753d6f8ab04b7351b4`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.doc_estatus, public.doc_venta_encabezado, public.doc_venta_propuesta, public.doc_venta_propuesta_condicion_pago, public.doc_venta_propuesta_doc_tipo, public.doc_venta_propuesta_plantilla, public.doc_venta_propuesta_seccion.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ventas.ctec_doc_venta_propuesta_versiones.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `ventas.ctec_doc_venta_propuesta_pago_valido(p_id_doc_venta_propuesta bigint)`
- Fuente S3 fila 205; MD5 `4710ece6e5852bb3d2620e6b13a4d2f0`; retorno `boolean`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_propuesta_condicion_pago.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `ventas.ctec_doc_venta_propuesta_partidas(p_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 206; MD5 `aab94ea92d66cbcdc02ab8f68f34115c`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_detalle_propuesta, public.doc_venta_detalle_propuesta_especificacion, public.doc_venta_propuesta.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver].
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `ventas.ctec_doc_venta_propuesta_plantillas()`
- Fuente S3 fila 207; MD5 `edf55b0aa990a8deb04db6556c06e3a7`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_propuesta_plantilla, public.doc_venta_propuesta_plantilla_seccion.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `ventas.ctec_doc_venta_propuesta_reporte_configuracion(p_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 208; MD5 `e5d787a8ec2a6ba79183356aa4fbdfb2`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_propuesta, public.doc_venta_propuesta_plantilla, public.rpt_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `ventas.ctec_doc_venta_propuesta_snapshot(p_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 209; MD5 `3a060b63d6fb40c20e3b5f550ec4290d`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.cliente, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.doc_venta_propuesta, public.doc_venta_propuesta_condicion_pago, public.doc_venta_propuesta_plantilla, public.doc_venta_propuesta_seccion.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: sum [esquema/firma por resolver]; ventas.ctec_doc_venta_propuesta_archivos; ventas.ctec_doc_venta_propuesta_partidas; ventas.ctec_doc_venta_propuesta_reporte_configuracion.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `ventas.ctec_doc_venta_propuesta_tipo_validar()`
- Fuente S3 fila 210; MD5 `dbb501c37c47cbd2665b56e97fdb569d`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_encabezado, public.doc_venta_propuesta_doc_tipo.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if tg_op = ''`; `if not exists (`; `return new;`.

### `ventas.ctec_doc_venta_propuesta_validar(p_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 211; MD5 `64323cfaf56b45c91ae71f90e66ba181`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.doc_venta_detalle_propuesta, public.doc_venta_propuesta, public.doc_venta_propuesta_seccion.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ventas.ctec_doc_venta_propuesta_pago_valido.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `ventas.ctec_doc_venta_propuesta_version_actualizar()`
- Fuente S3 fila 212; MD5 `08bbe48da9e4d9ef0772db1112f6c74c`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_propuesta.
- Escrituras directas detectadas: UPDATE public.doc_venta_propuesta.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo; trigger/NEW/OLD.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return new;`.

### `ventas.ctec_doc_venta_propuesta_version_validar()`
- Fuente S3 fila 213; MD5 `edc466a9511d10b80d842cb5bad847ea`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_propuesta, public.doc_venta_propuesta_version.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD; bloqueo; excepciones.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `perform 1`; `if not found then`; `if new.revision <> v_revision_esperada then`; `return new;`.

### `ventas.ctec_doc_venta_propuesta_versiones(p_id_doc_venta_encabezado bigint)`
- Fuente S3 fila 214; MD5 `489bcac5dd6472ab1622d048d2877da7`; retorno `jsonb`; lenguaje sql; prokind f; volatilidad s; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_propuesta, public.doc_venta_propuesta_archivo, public.doc_venta_propuesta_version, public.doc_venta_propuesta_version_envio.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.

### `ventas.ctec_impedir_mutacion_inmutable()`
- Fuente S3 fila 215; MD5 `08188ab1353ad59b554e0219901f30a2`; retorno `trigger`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: ninguno identificado por patrón.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: trigger/NEW/OLD; excepciones.

### `web.json_doc_venta_extra_historial_individual(_id_rh_empleado bigint, _id_doc_venta_encabezado bigint)`
- Fuente S3 fila 216; MD5 `1a7c50c4f79359ba0235e82dc55ce5a8`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.con_poliza_encabezado, public.doc_estatus, public.doc_venta_estatus, public.rh_empleado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return respuesta;`.

### `web.json_doc_venta_extra_informacion(_id_rh_empleado bigint, _id_doc_venta_encabezado bigint)`
- Fuente S3 fila 217; MD5 `a90d0b44a9c37373a09333f41aab39be`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_encabezado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return respuesta;`.

### `web.lst_doc_venta_detalles(_id_empleado bigint, _id_doc_venta_encabezado bigint)`
- Fuente S3 fila 218; MD5 `a58e15da560416f330b7a6227bca2388`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_venta_detalle, public.inv_producto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(resultado, '');`.

### `web.lst_doc_ventaseguimiento(_id_rh_empleado bigint, _descripcion character varying)`
- Fuente S3 fila 219; MD5 `97e60647048e17c8d9514c298a3a658a`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.cliente, public.cliente_contacto, public.doc_estatus, public.doc_tipo, public.doc_venta_encabezado, public.doc_venta_encabezado_extra, public.doc_venta_estatus, public.fin_moneda, public.fin_movimiento_venta_referencia, public.rh_empleado, public.rh_empleado_doc_estatus_visible, public.rh_empleado_privilegio.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: array_a_registro [esquema/firma por resolver]; sp_doc_venta_detalle_impuesto_retencion [esquema/firma por resolver]; sp_doc_venta_encabezado_saldo [esquema/firma por resolver]; sp_doc_venta_encabezado_select_descuento [esquema/firma por resolver]; sp_doc_venta_encabezado_select_descuento_detalle_2 [esquema/firma por resolver]; sp_doc_venta_encabezado_select_importe [esquema/firma por resolver]; sp_doc_venta_encabezado_total_select [esquema/firma por resolver].
- IDs cfg_documento candidatos: 300, 397, 398.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(resultado, '');`.

### `web.lst_empleado_doc_venta(_id_empleado bigint, _id_empleado_doc_venta bigint)`
- Fuente S3 fila 220; MD5 `ae7b1d601d37516bdb36082cfe3d7fe4`; retorno `jsonb`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.cfg_documento, public.rh_departamento, public.rh_empleado.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: array_to_row [esquema/firma por resolver].
- IDs cfg_documento candidatos: 1.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return coalesce(resultado, '');`.

### `web.sp_doc_venta_encabezado_update(_id_cliente bigint, _id_doc_tipo bigint, _fecha date, _dias integer, _observaciones character varying, _domicilio character varying, _referencia character varying, _id_rh_empleado bigint, _id_cliente_domicilio bigint, _id bigint, _id_doc_cobro bigint)`
- Fuente S3 fila 221; MD5 `21f0eb68e688edabd32d33b59e5718c7`; retorno `bigint`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_tipo, public.doc_venta_encabezado.
- Escrituras directas detectadas: UPDATE public.doc_venta_encabezado.
- Dependencias candidatas: ninguna por patrón.
- Alertas: DML/DDL sobre objetos de catálogo.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `if found then`; `return respuesta;`.

### `web.stp_doc_venta_prueba(_fecha date)`
- Fuente S3 fila 222; MD5 `26953c4f6f24fbb3fd2089605f98ce8e`; retorno `json`; lenguaje plpgsql; prokind f; volatilidad v; security_definer False.
- Objetos de catálogo referidos: public.doc_impuesto, public.doc_tipo, public.doc_venta_detalle, public.doc_venta_detalle_impuesto, public.doc_venta_encabezado, public.inv_producto.
- Escrituras directas detectadas: ninguna por patrón; NO implica inocuidad.
- Dependencias candidatas: ninguna por patrón.
- Alertas: sin alertas léxicas en patrones seleccionados; validar efectos indirectos.
- Fragmentos de control detectados (literales de texto omitidos, no código ejecutable): `return respuesta;`.

## 9. Triggers recuperados (40)
La definición de cada trigger acredita evento, tabla y función asociada en MASTER; no ejecutar ni desactivar. O = origin; confirmar estado actual.
- S3 fila 223; `public.doc_venta_comision` / `_tr_doc_venta_comision` / estado O: `CREATE TRIGGER _tr_doc_venta_comision BEFORE UPDATE ON public.doc_venta_comision FOR EACH ROW EXECUTE FUNCTION tr_doc_venta_comision()`
- S3 fila 224; `public.doc_venta_detalle` / `tr_doc_venta_detalle_delete` / estado O: `CREATE TRIGGER tr_doc_venta_detalle_delete AFTER DELETE ON public.doc_venta_detalle FOR EACH ROW EXECUTE FUNCTION _tr_doc_venta_detalle_delete()`
- S3 fila 225; `public.doc_venta_detalle` / `tr_doc_venta_detalle_elimina_after` / estado O: `CREATE TRIGGER tr_doc_venta_detalle_elimina_after AFTER DELETE ON public.doc_venta_detalle FOR EACH ROW EXECUTE FUNCTION _tr_doc_venta_detalle_elimina_after()`
- S3 fila 226; `public.doc_venta_detalle` / `tr_doc_venta_detalle_insert` / estado O: `CREATE TRIGGER tr_doc_venta_detalle_insert BEFORE INSERT ON public.doc_venta_detalle FOR EACH ROW EXECUTE FUNCTION _tr_doc_venta_detalle_insert()`
- S3 fila 227; `public.doc_venta_detalle` / `tr_doc_venta_detalle_inserta_antes` / estado O: `CREATE TRIGGER tr_doc_venta_detalle_inserta_antes BEFORE INSERT ON public.doc_venta_detalle FOR EACH ROW EXECUTE FUNCTION _tr_doc_venta_detalle_inserta_antes()`
- S3 fila 228; `public.doc_venta_detalle` / `tr_doc_venta_detalle_update` / estado O: `CREATE TRIGGER tr_doc_venta_detalle_update AFTER UPDATE ON public.doc_venta_detalle FOR EACH ROW EXECUTE FUNCTION _tr_doc_venta_detalle_update()`
- S3 fila 229; `public.doc_venta_detalle` / `trg_ctec_doc_venta_detalle_delete_revision` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_detalle_delete_revision AFTER DELETE ON public.doc_venta_detalle FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_detalle_marcar_revision()`
- S3 fila 230; `public.doc_venta_detalle` / `trg_ctec_doc_venta_detalle_insert_revision` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_detalle_insert_revision AFTER INSERT ON public.doc_venta_detalle FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_detalle_marcar_revision()`
- S3 fila 231; `public.doc_venta_detalle` / `trg_ctec_doc_venta_detalle_update_revision` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_detalle_update_revision AFTER UPDATE OF id_doc_venta_encabezado, id_inv_producto, cantidad, descuento, precio, importe, codigo, observaciones, descripcion, descuento_general, tc, eliminar, id_fin_moneda, partida ON public.doc_venta_detalle FOR EACH ROW WHEN ((old.* IS DISTINCT FROM new.*)) EXECUTE FUNCTION ventas.ctec_doc_venta_detalle_marcar_revision()`
- S3 fila 232; `public.doc_venta_detalle_componente` / `tr_doc_venta_detalle_componente_inserta` / estado O: `CREATE TRIGGER tr_doc_venta_detalle_componente_inserta BEFORE INSERT ON public.doc_venta_detalle_componente FOR EACH ROW EXECUTE FUNCTION _tr_doc_venta_detalle_componente_inserta()`
- S3 fila 233; `public.doc_venta_detalle_concepto` / `tr_doc_venta_detalle_concepto` / estado O: `CREATE TRIGGER tr_doc_venta_detalle_concepto AFTER INSERT OR UPDATE ON public.doc_venta_detalle_concepto FOR EACH ROW EXECUTE FUNCTION _tr_doc_venta_detalle_concepto()`
- S3 fila 234; `public.doc_venta_detalle_concepto` / `tr_doc_venta_detalle_concepto_elimina` / estado O: `CREATE TRIGGER tr_doc_venta_detalle_concepto_elimina AFTER DELETE ON public.doc_venta_detalle_concepto FOR EACH ROW EXECUTE FUNCTION _tr_doc_venta_detalle_concepto_elimina()`
- S3 fila 235; `public.doc_venta_detalle_extra` / `tr_doc_venta_detalle_extra` / estado O: `CREATE TRIGGER tr_doc_venta_detalle_extra BEFORE INSERT OR UPDATE ON public.doc_venta_detalle_extra FOR EACH ROW EXECUTE FUNCTION _tr_doc_venta_detalle_extra()`
- S3 fila 236; `public.doc_venta_detalle_impuesto` / `trg_ctec_doc_venta_detalle_impuesto_revision` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_detalle_impuesto_revision AFTER INSERT OR DELETE OR UPDATE ON public.doc_venta_detalle_impuesto FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_detalle_impuesto_marcar_revision()`
- S3 fila 237; `public.doc_venta_detalle_prod` / `_tr_doc_venta_detalle_prod_insert` / estado O: `CREATE TRIGGER _tr_doc_venta_detalle_prod_insert BEFORE INSERT ON public.doc_venta_detalle_prod FOR EACH ROW EXECUTE FUNCTION tr_doc_venta_detalle_prod()`
- S3 fila 238; `public.doc_venta_detalle_propuesta` / `trg_ctec_doc_venta_detalle_propuesta_revision` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_detalle_propuesta_revision AFTER INSERT OR DELETE OR UPDATE ON public.doc_venta_detalle_propuesta FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_propuesta_hijo_marcar_revision()`
- S3 fila 239; `public.doc_venta_detalle_propuesta` / `trg_ctec_doc_venta_detalle_propuesta_validar` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_detalle_propuesta_validar BEFORE INSERT OR UPDATE OF id_doc_venta_propuesta, id_doc_venta_detalle ON public.doc_venta_detalle_propuesta FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_detalle_propuesta_validar()`
- S3 fila 240; `public.doc_venta_detalle_propuesta_especificacion` / `trg_ctec_doc_venta_propuesta_especificacion_revision` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_propuesta_especificacion_revision AFTER INSERT OR DELETE OR UPDATE ON public.doc_venta_detalle_propuesta_especificacion FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_propuesta_especificacion_marcar_revision()`
- S3 fila 241; `public.doc_venta_encabezado` / `tr_doc_venta_encabezado` / estado O: `CREATE TRIGGER tr_doc_venta_encabezado BEFORE INSERT OR UPDATE ON public.doc_venta_encabezado FOR EACH ROW EXECUTE FUNCTION _tr_doc_venta_encabezado()`
- S3 fila 242; `public.doc_venta_encabezado` / `tr_doc_venta_encabezado_update` / estado O: `CREATE TRIGGER tr_doc_venta_encabezado_update AFTER UPDATE ON public.doc_venta_encabezado FOR EACH ROW EXECUTE FUNCTION _tr_doc_venta_encabezado_update()`
- S3 fila 243; `public.doc_venta_encabezado` / `tr_doc_venta_revisa_folio` / estado O: `CREATE TRIGGER tr_doc_venta_revisa_folio BEFORE UPDATE ON public.doc_venta_encabezado FOR EACH ROW EXECUTE FUNCTION _tr_doc_venta_folio()`
- S3 fila 244; `public.doc_venta_encabezado` / `trg_ctec_doc_venta_encabezado_update_revision` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_encabezado_update_revision AFTER UPDATE OF id_cliente, id_doc_tipo, fecha, dias, observaciones, domicilio, referencia, folio, id_rh_empleado, id_cliente_sucursal, id_cliente_domicilio, id_fin_moneda, tc_general, ordencompra, id_doc_cobro, terminopago, observacion_a, observacion_b, id_cliente_contacto, id_crm_proyecto, id_crm_contacto, fecha_entrega, id_crm_oportunidad, correo ON public.doc_venta_encabezado FOR EACH ROW WHEN ((old.* IS DISTINCT FROM new.*)) EXECUTE FUNCTION ventas.ctec_doc_venta_encabezado_marcar_revision()`
- S3 fila 245; `public.doc_venta_encabezado_extra_relacion` / `tr_doc_venta_encabezado_extra_relacion` / estado O: `CREATE TRIGGER tr_doc_venta_encabezado_extra_relacion BEFORE INSERT ON public.doc_venta_encabezado_extra_relacion FOR EACH ROW EXECUTE FUNCTION _tr_doc_venta_encabezado_extra_relacion_inserta()`
- S3 fila 246; `public.doc_venta_encabezado_sat` / `_tr_doc_venta_encabezado_sat` / estado O: `CREATE TRIGGER _tr_doc_venta_encabezado_sat BEFORE UPDATE ON public.doc_venta_encabezado_sat FOR EACH ROW EXECUTE FUNCTION tr_doc_venta_encabezado_sat()`
- S3 fila 247; `public.doc_venta_encabezado_sat` / `tr_doc_venta_sat_revisa_folio` / estado O: `CREATE TRIGGER tr_doc_venta_sat_revisa_folio BEFORE INSERT ON public.doc_venta_encabezado_sat FOR EACH ROW EXECUTE FUNCTION _tr_doc_venta_sat_folio()`
- S3 fila 248; `public.doc_venta_encabezado_sat` / `trg_venta_insert_cfdi_sat` / estado O: `CREATE TRIGGER trg_venta_insert_cfdi_sat BEFORE INSERT ON public.doc_venta_encabezado_sat FOR EACH ROW EXECUTE FUNCTION venta.set_cfdi_xml()`
- S3 fila 249; `public.doc_venta_estatus` / `_tr_doc_venta_estatus_inserta` / estado O: `CREATE TRIGGER _tr_doc_venta_estatus_inserta AFTER INSERT ON public.doc_venta_estatus FOR EACH ROW EXECUTE FUNCTION _tr_doc_venta_estatus_inserta()`
- S3 fila 250; `public.doc_venta_propuesta` / `trg_ctec_doc_venta_propuesta_marcar_revision` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_propuesta_marcar_revision BEFORE UPDATE OF id_doc_venta_propuesta_plantilla, tipo, titulo, asunto, fecha_vigencia, id_rh_empleado_responsable, observaciones ON public.doc_venta_propuesta FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_propuesta_marcar_revision()`
- S3 fila 251; `public.doc_venta_propuesta` / `trg_ctec_doc_venta_propuesta_tipo_validar` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_propuesta_tipo_validar BEFORE INSERT OR UPDATE OF id_doc_venta_encabezado ON public.doc_venta_propuesta FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_propuesta_tipo_validar()`
- S3 fila 252; `public.doc_venta_propuesta_archivo` / `tr_ctec_doc_venta_propuesta_archivo_ubicacion` / estado O: `CREATE TRIGGER tr_ctec_doc_venta_propuesta_archivo_ubicacion BEFORE INSERT OR UPDATE OF id_doc_venta_propuesta, id_doc_venta_detalle, id_doc_venta_propuesta_seccion, tipo, pie_imagen ON public.doc_venta_propuesta_archivo FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_propuesta_archivo_validar_ubicacion()`
- S3 fila 253; `public.doc_venta_propuesta_archivo` / `trg_ctec_doc_venta_propuesta_archivo_inmutable` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_propuesta_archivo_inmutable BEFORE DELETE OR UPDATE ON public.doc_venta_propuesta_archivo FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_propuesta_archivo_inmutable()`
- S3 fila 254; `public.doc_venta_propuesta_archivo` / `trg_ctec_doc_venta_propuesta_archivo_revision` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_propuesta_archivo_revision AFTER INSERT OR DELETE OR UPDATE ON public.doc_venta_propuesta_archivo FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_propuesta_hijo_marcar_revision()`
- S3 fila 255; `public.doc_venta_propuesta_archivo` / `trg_ctec_doc_venta_propuesta_archivo_validar` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_propuesta_archivo_validar BEFORE INSERT OR UPDATE OF id_doc_venta_propuesta, id_doc_venta_detalle, id_doc_venta_propuesta_version ON public.doc_venta_propuesta_archivo FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_propuesta_archivo_validar()`
- S3 fila 256; `public.doc_venta_propuesta_condicion_pago` / `trg_ctec_doc_venta_propuesta_pago_revision` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_propuesta_pago_revision AFTER INSERT OR DELETE OR UPDATE ON public.doc_venta_propuesta_condicion_pago FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_propuesta_hijo_marcar_revision()`
- S3 fila 257; `public.doc_venta_propuesta_seccion` / `trg_ctec_doc_venta_propuesta_seccion_revision` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_propuesta_seccion_revision AFTER INSERT OR DELETE OR UPDATE ON public.doc_venta_propuesta_seccion FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_propuesta_hijo_marcar_revision()`
- S3 fila 258; `public.doc_venta_propuesta_version` / `trg_ctec_doc_venta_propuesta_version_actualizar` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_propuesta_version_actualizar AFTER INSERT ON public.doc_venta_propuesta_version FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_propuesta_version_actualizar()`
- S3 fila 259; `public.doc_venta_propuesta_version` / `trg_ctec_doc_venta_propuesta_version_inmutable` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_propuesta_version_inmutable BEFORE DELETE OR UPDATE ON public.doc_venta_propuesta_version FOR EACH ROW EXECUTE FUNCTION ventas.ctec_impedir_mutacion_inmutable()`
- S3 fila 260; `public.doc_venta_propuesta_version` / `trg_ctec_doc_venta_propuesta_version_validar` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_propuesta_version_validar BEFORE INSERT ON public.doc_venta_propuesta_version FOR EACH ROW EXECUTE FUNCTION ventas.ctec_doc_venta_propuesta_version_validar()`
- S3 fila 261; `public.doc_venta_propuesta_version_envio` / `trg_ctec_doc_venta_propuesta_version_envio_inmutable` / estado O: `CREATE TRIGGER trg_ctec_doc_venta_propuesta_version_envio_inmutable BEFORE DELETE OR UPDATE ON public.doc_venta_propuesta_version_envio FOR EACH ROW EXECUTE FUNCTION ventas.ctec_impedir_mutacion_inmutable()`
- S4 fila 40; `public.fin_movimiento_venta_referencia` / `tr_fin_movimiento_venta_referencia` / estado O: `CREATE TRIGGER tr_fin_movimiento_venta_referencia AFTER INSERT OR DELETE OR UPDATE ON public.fin_movimiento_venta_referencia FOR EACH ROW EXECUTE FUNCTION _tr_fin_movimiento_venta_referencia()`

## 10. Pendientes de validación
- Validación funcional en incidencia real y comparación de hashes, parámetros, dependencias y configuración en cliente.
- La extracción complementaria cubre 25 nombres seleccionados, no el cierre transitivo completo de dependencias; especialmente inventarios, contabilidad, reportes y SQL dinámico. Faltantes se investigan bajo demanda.
- Perfiles léxicos de 257 firmas; reglas de las funciones críticas de sección 4 revisadas directamente. No afirmar que todas tienen auditoría semántica exhaustiva.
- Diagnóstico reutilizable sin ejecución de prueba. No efectuar cambios de producción, no registrar hallazgos como incidencias confirmadas hasta verificar.
- Conservar evidencia original restringida; las fórmulas de código no sustituyen normativa vigente ni asesoría fiscal.
