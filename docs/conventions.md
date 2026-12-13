# Convenciones de base de datos Arcarius

## Nombres

- Tablas y columnas: `snake_case`.
- Llave primaria estándar: `id`.
- Llaves foráneas: `id_<tabla_o_entidad>`.
- Fechas de registro: `fecha_registro`.
- Indicadores booleanos: nombres afirmativos, por ejemplo `activo`, `web`, `realizado`.
- Importes en moneda local: sufijo `_ml`.
- Importes en moneda extranjera: sufijo `_me`.

## Tipos recomendados

- Identificadores: respetar el tipo real de la tabla padre (`bigint` o `integer`).
- Importes: `numeric(18, 6)` cuando requieran precisión financiera.
- Fechas sin hora: `date`.
- Fechas con hora: `timestamp` o `timestamp with time zone` según el módulo existente.
- Configuraciones variables: `jsonb` cuando no justifique columnas físicas.
- Textos de consulta o contenido largo: `text`.

## Restricciones

- Toda tabla nueva debe tener llave primaria.
- Las relaciones funcionales deben utilizar llave foránea cuando no afecte procesos legacy.
- Las restricciones únicas deben representar reglas reales de negocio.
- Evitar `ON DELETE CASCADE` salvo que la dependencia sea estrictamente de composición.

## Índices

Crear índices para:

- Llaves foráneas usadas en joins frecuentes.
- Campos de fecha usados en filtros.
- Estatus y campos activos cuando exista suficiente selectividad.
- Combinaciones utilizadas como claves funcionales.

## SQL para dashboards

- Las consultas deben devolver alias estables.
- Alias recomendados para gráficos: `descripcion`, `valor`, `serie`, `parametro`, `link`.
- No debe enviarse SQL libre desde Angular.
- Los filtros deben validarse en API y enlazarse como parámetros.
- Las consultas deben indicar los parámetros soportados mediante comentarios.
