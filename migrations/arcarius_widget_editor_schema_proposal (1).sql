# Arcarius SI Tablero - Proyecto del Editor Visual de Widgets

## 1. Propósito

Crear dentro de Arcarius un configurador visual para diseñar, probar, publicar y asignar widgets a tableros sin insertar manualmente registros ni depender de cambios de código para cada indicador.

El usuario objetivo es soporte, consultoría, administración o personal con conocimientos básicos de SQL y permisos explícitos para ejecutar consultas de prueba.

## 2. Flujo funcional

1. Catálogo de widgets.
2. Alta o duplicado de widget.
3. Datos generales.
4. Consulta SQL de solo lectura.
5. Detección y configuración de parámetros.
6. Validación segura en API.
7. Preview limitado y metadatos JDBC.
8. Mapeo semántico de columnas.
9. Selección y diseño de visualización.
10. Configuración de interacciones.
11. Guardado como borrador.
12. Publicación versionada.
13. Asignación a `rpt_tablero` mediante la instancia existente en `rpt_tablero_detalle`.
14. Consumo desde SI Tablero.

## 3. Arquitectura

```text
Angular Widget Editor
        |
        | DTO parametrizado
        v
Arcarius API
  - validador SQL
  - binding de parámetros
  - ejecución read-only
  - límite y timeout
  - metadatos JDBC
        |
        v
PostgreSQL
  - rol de solo lectura
  - tablas de widgets y versiones
  - tablas de tableros existentes
```

## 4. Componentes Angular

```text
si-tablero/
├── pages/widget-catalogo
├── pages/widget-editor
├── components/widget-general-form
├── components/widget-sql-editor
├── components/widget-parameter-editor
├── components/widget-query-preview
├── components/widget-column-mapper
├── components/widget-visual-config
├── components/widget-live-preview
├── components/widget-interaction-editor
├── components/widget-dashboard-assignment
└── components/widget-version-history
```

El preview debe usar el mismo adaptador de visualización que el visor final de SI Tablero.

## 5. Modelo de datos

- `rpt_widget`: identidad reutilizable.
- `rpt_widget_version`: SQL y configuración versionada.
- `rpt_widget_parametro`: parámetros y controles.
- `rpt_widget_columna`: metadatos y rol semántico.
- `rpt_widget_interaccion`: acciones configurables.
- `rpt_tablero_detalle_widget`: puente con el modelo actual.
- `rpt_widget_ejecucion`: auditoría técnica.
- `rpt_widget_plantilla`: configuraciones iniciales reutilizables.

## 6. Seguridad

- Solo `SELECT` o `WITH ... SELECT`.
- Prohibir DML, DDL y múltiples sentencias.
- No confiar en regex como única defensa.
- Usar rol PostgreSQL de solo lectura.
- Aplicar transacción read-only, timeout y límite.
- Parámetros con binding real.
- No exponer errores internos completos.
- Separar permisos para crear, ejecutar preview, publicar y asignar.

## 7. Versionado

- Los cambios se guardan como borrador.
- Una versión publicada no se modifica.
- Las nuevas modificaciones crean otra versión.
- Los tableros utilizan la versión publicada salvo una asignación explícita.
- Debe ser posible archivar y volver a una versión anterior mediante una nueva publicación controlada.

## 8. MVP

El MVP debe incluir:

- Catálogo.
- Alta y edición de borrador.
- SQL editor básico.
- Parámetros.
- Preview seguro.
- Metadatos de columnas.
- Mapeo dimensión/medida/serie.
- Tabla, tarjeta, barras y líneas.
- Guardar, publicar y asignar.
- Auditoría técnica básica.

## 9. Mejoras futuras

- Constructor visual de consultas.
- Drag and drop de columnas.
- Constructor de joins basado en Database Reference.
- Fórmulas calculadas.
- Plantillas por módulo.
- Cache y refresco programado.
- Asistente de IA para sugerir visualización y explicar errores.
- Biblioteca interna de widgets certificados.

## 10. Criterio de éxito

Un usuario autorizado debe poder crear un widget, probarlo con parámetros, convertirlo visualmente en un gráfico, publicarlo, asignarlo a un tablero y verlo funcionar en SI Tablero sin insertar manualmente registros.
