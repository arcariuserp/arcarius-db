# Guía para utilizar Arcarius Database Reference con Codex

Antes de desarrollar una funcionalidad:

1. Identificar el módulo involucrado.
2. Revisar las tablas disponibles en `tables/<modulo>/`.
3. Revisar relaciones en `docs/relationships.md`.
4. Buscar consultas existentes en `queries/`.
5. Confirmar que todas las columnas utilizadas estén documentadas.
6. Si falta una estructura, solicitarla o crear un archivo marcado como pendiente; no asumirla.

## Para cambios nuevos

Codex debe crear una migración con nombre como:

```text
migrations/V20260718_01__descripcion_del_cambio.sql
```

La migración debe incluir:

- Comentario funcional.
- Sentencias `CREATE` o `ALTER`.
- Índices.
- Restricciones.
- Comentarios sobre compatibilidad.

## Para consultas nuevas

Guardar una copia de referencia en:

```text
queries/<modulo>/<nombre_consulta>.sql
```

Cada consulta debe declarar:

- Objetivo.
- Parámetros.
- Columnas de salida.
- Tablas involucradas.
- Consideraciones de rendimiento.
