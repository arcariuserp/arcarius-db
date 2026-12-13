# Revision de planificacion antes del timbrado

## Aplicacion

Ejecutar el archivo vecino `log_planifica_buscar.sql` como reemplazo directo de la funcion existente. No requiere la funcion intermedia ni la migracion propuesta anteriormente. La funcion no se ha ejecutado desde Codex contra una base real.

Firma y contrato conservados: `(bigint, bigint, date, date) returns jsonb`, con `dataSource` y `columns`. La API sigue llamando directamente a esta funcion mediante PreparedStatement, con MdlMensaje y conexion por token.

## Datos agregados

- Transporte y placas, operador/RFC/licencia, origen/destino y sus codigos postales.
- Cantidad de partidas, peso en kg (suma del mismo campo que usa el XML), partidas peligrosas e indicador internacional.
- `validacion_estado`, `validacion_pendientes`, `validacion_avisos`, `validacion_fecha`.
- `validacion_errores` y `validacion_advertencias`: arreglos con grupo y codigo; las partidas incluyen id, descripcion y campos faltantes.
- `uuid` sigue procediendo de `public.log_planifica_sat.uuid`, y ahora figura en `columns`. No representa un historial de intentos ni certifica que el CFDI siga vigente ante el SAT.

La columna Revision de Angular abre un offcanvas con el detalle y acceso al documento. El estado SinPendientes significa que las comprobaciones implementadas no detectaron faltantes; no sustituye las validaciones del PAC.

## Criterios y dependencias

Se revisan campos de operador, figura, vehiculo, poliza, fechas, distancia, existencia de codigos postales/colonia/municipio y campos basicos de mercancias. Los campos del vehiculo, operador y mercancias se basan en el DDL documentado y en `stp_cfdi_carta_porte_xml31.sql`.

Se reutiliza `logistica.validar_cartaporte_timbrado(bigint)`, que a su vez utiliza `logistica.validar_cofepris_cartaporte(bigint)`. Deben existir con sus tablas dependientes y permisos en cada cliente. Un fallo de SQL se devuelve como error por la API; no se presenta como revision correcta.

No se agrega una fecha de vencimiento de licencia porque no esta documentada. La existencia de un RFC o de un domicilio en catalogos no verifica su validez fiscal ni todas sus relaciones geograficas. Los requisitos especiales cubren las reglas ya implementadas en el validador existente, no una nueva certificacion exhaustiva.

Las polizas se seleccionan como en Carta Porte: responsabilidad civil, vigente con menor id; si no hay, ultima vencida y despues futura. El aviso de cobertura del viaje compara las fechas de la poliza mostrada, no combina periodos de varias renovaciones. La vigencia se calcula contra current_date del servidor.

El cambio de INNER JOIN a LEFT JOIN en con_activo es deliberado: una carta sin unidad debe permanecer visible para poder corregirla. Se conserva el join SAT original; si un cliente permite varias filas SAT por carta, verificar la cardinalidad antes de cambiar su seleccion de UUID.

Se mantiene el comportamiento original de `_id_empleado`: no filtra filas. No se inventaron reglas de permisos nuevas. Las revisiones son actuales, incluso para documentos con UUID; no reconstruyen la informacion del XML timbrado.

## Validacion recomendada en base de pruebas

1. Listado sin registros: dataSource vacio, columns completo.
2. Carta sin unidad/operador: visible y con pendientes correspondientes.
3. Carta sin partidas y otra con partidas incompletas: conteos y campos faltantes consistentes.
4. Seguro vencido ayer, vence hoy, en 30 dias, en 31 dias y futuro: estados correctos.
5. Seguro vigente hoy que vence antes de la llegada: aviso SeguroNoCubreViaje.
6. Carta internacional o COFEPRIS incompleta: mismos errores que validar_cartaporte_timbrado.
7. Mercancias peligrosas: revisar claves, embalaje y seguro ambiental.
8. Documento con UUID y otro sin UUID: mostrar el valor real o Sin UUID registrado.
9. Datos completos: SinPendientes con conteos cero; los avisos de seguro generan Avisos.
10. Comparar cantidad de filas con la funcion anterior: solo deben incorporarse los viajes antes ocultos por falta de unidad, salvo cambios de datos concurrentes.
11. Ejecutar EXPLAIN ANALYZE con un rango representativo: las revisiones son por documento. Revisar indices existentes de log_planifica_detalle(id_log_planifica), log_planifica_sat(id_log_planifica), con_activo_seguro(id_con_activo, id_con_activo_seguro_tipo) y las tablas de validacion antes de crear indices nuevos.

No se modifican tablas ni se crean indices automaticamente. La reversion consiste en restaurar la definicion anterior conservada por el desarrollador.
