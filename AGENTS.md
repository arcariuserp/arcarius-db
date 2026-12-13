# Instrucciones para agentes de desarrollo

Estas reglas aplican para Codex y cualquier agente que utilice este repositorio como referencia.

## Uso permitido

Este repositorio puede utilizarse para:

- Consultar nombres reales de tablas y columnas.
- Identificar tipos de datos.
- Comprender relaciones y llaves foráneas.
- Diseñar consultas SQL.
- Crear DTO, modelos TypeScript, entidades Java y repositorios.
- Preparar migraciones para nuevas funciones.

## Reglas obligatorias

1. No inventar tablas, columnas, tipos, restricciones o relaciones.
2. Si una columna necesaria no aparece documentada, reportar la ausencia.
3. No modificar archivos de `tables/` como forma de implementar cambios.
4. Todo cambio estructural nuevo debe entregarse en `migrations/`.
5. Utilizar parámetros enlazados en Java/Spring; no concatenar valores del usuario en SQL.
6. Revisar `docs/conventions.md` antes de proponer nombres nuevos.
7. Revisar `docs/relationships.md` antes de escribir joins.
8. Mantener compatibilidad con PostgreSQL 13 o superior, salvo indicación contraria.
9. No asumir que los nombres físicos coinciden con nombres de dominio del frontend.
10. No incluir datos reales o sensibles en ejemplos.

## Formato de respuesta esperado para cambios de base de datos

Cuando se solicite un cambio, entregar:

- Resumen funcional.
- Tablas afectadas.
- Script de migración.
- Script de reversión cuando sea viable.
- Índices recomendados.
- Riesgos de compatibilidad.
- Cambios requeridos en API.
- Cambios requeridos en Angular.
- Pruebas SQL sugeridas.


## Estructura
arcarius-db-knowledge/
│
├── README.md       guía para que cualquier integrante sepa cómo usar y actualizar el repositorio.
├── AGENTS.md       instrucciones para los agentes compatibles con ese archivo.
|
├── arquitectura/
│   ├── panorama-base-datos.md
│   ├── convenciones.md
│   └── estatus-documentos.md
|
│
├── docs/
|
├── examples/
|
├── migrations/
|
├── prompts/
|
├── queries/
|
├── vews/
|
├── tablas/
│   ├── public/
│   │   ├── inv_stock.md
│   │   ├── inv_stock_auxiliar.md
│   │   └── doc_compra_detalle.md
│   └── ...
│   │
├── functions/
│   ├── inventario/
│   ├── finanzas/
│   └── sistema/
│
├── process/
│   ├── inventarios/
│   ├── compras/
│   └── ventas/
│
└── support/
│   ├── inventario/
│   └── diagnosticos-generales/
│
├── tests/
│   ├── inventario/
│   └── finanzas/
│
└── tools/
    ├── extraccion/
    └── comparacion/