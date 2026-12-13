# Arcarius Database Reference

Repositorio de referencia técnica de la base de datos PostgreSQL utilizada por Arcarius ERP.

Este proyecto no contiene una copia completa de producción ni datos reales. Su objetivo es documentar únicamente las tablas, funciones, vistas, consultas y relaciones que participan activamente en el desarrollo de Arcarius Web y Arcarius API.

## Objetivos

- Permitir que desarrolladores y herramientas como Codex conozcan la estructura real de la base de datos.
- Evitar que se inventen tablas, columnas, tipos o relaciones.
- Centralizar la documentación técnica de PostgreSQL.
- Versionar las estructuras relevantes para el desarrollo.
- Facilitar la creación de consultas, DTO, entidades, repositorios y servicios.
- Documentar progresivamente las tablas de mayor uso, sin exportar las más de 1,400 tablas existentes.

## Reglas principales

1. Cada tabla debe documentarse en un archivo SQL independiente.
2. El nombre del archivo debe coincidir con el nombre real de la tabla.
3. Los archivos de `tables/` son referencias de estructuras existentes; no deben usarse como migraciones automáticas.
4. Los cambios nuevos deben colocarse en `migrations/`.
5. No deben incluirse datos personales, contraseñas, tokens, certificados, respaldos o información productiva.
6. No se deben inventar columnas ni relaciones no documentadas.
7. Si una estructura no está completa, debe indicarse mediante comentarios `TODO`.
8. Las consultas deben ser parametrizadas y documentar su salida esperada.
9. Cuando una tabla tenga funciones, triggers o vistas asociadas, deben referenciarse en el encabezado del archivo.
10. Antes de modificar una estructura documentada, debe compararse contra PostgreSQL.

## Estructura del proyecto

```text
Arcarius Database Reference/
├── README.md
├── AGENTS.md
├── arcarius-database.code-workspace.example
├── docs/
│   ├── conventions.md
│   ├── relationships.md
│   ├── modules.md
│   ├── codex-instructions.md
│   └── documentation-status.md
├── tables/
│   ├── dashboard/
│   ├── security/
│   ├── hr/
│   ├── sales/
│   ├── purchases/
│   ├── inventory/
│   └── config/
├── functions/
├── views/
├── queries/
├── migrations/
└── examples/
```

## Flujo recomendado para agregar una tabla

1. Obtener su definición real desde PostgreSQL o DataGrip.
2. Crear el archivo `tables/<modulo>/<tabla>.sql`.
3. Agregar comentarios funcionales al encabezado.
4. Documentar relaciones en `docs/relationships.md`.
5. Actualizar `docs/documentation-status.md`.
6. Agregar consultas de ejemplo cuando sea necesario.

## Estado inicial

La primera versión se enfoca en:

- Dashboards.
- Seguridad de usuarios.
- Recursos humanos.
- Ventas.
- Compras.
- Inventarios.
- Configuración general.
