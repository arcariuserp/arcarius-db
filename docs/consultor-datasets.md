# Registro de datasets del Consultor

## Convencion de vistas

- Schema obligatorio: `tablero`.
- Nombre obligatorio: `vw_ds_<dominio>` en `snake_case`.
- Objetos admitidos: vistas y vistas materializadas.
- El nombre registrado debe estar calificado, por ejemplo `tablero.vw_ds_ventas`.
- Las columnas deben tener alias estables; cambiar o eliminar un alias rompe la configuracion del dataset.
- Los filtros organizacionales visibles no sustituyen las reglas de seguridad de la vista.

## Revision previa de una vista

```sql
select table_schema, table_name, column_name, data_type, ordinal_position
from information_schema.columns
where table_schema = 'tablero'
  and table_name = 'vw_ds_ejemplo'
order by ordinal_position;
```

## Plantilla de registro

Reemplazar los valores de ejemplo por el nombre y las columnas reales de la vista. Ejecutar todo dentro de una transaccion.

```sql
begin;

with nuevo_dataset as (
    insert into rpt_dataset (descripcion, observaciones, vista, orden, activo)
    values (
        'Dataset de ejemplo',
        'Descripcion funcional del conjunto de datos.',
        'tablero.vw_ds_ejemplo',
        10,
        true
    )
    returning id
)
insert into rpt_dataset_campo (
    id_rpt_dataset,
    campo,
    descripcion,
    tipo_dato,
    visible,
    filtrable,
    multiple,
    orden,
    opciones
)
select id, 'organizacion', 'Organizacion', 'text', true, true, true, 10, null
from nuevo_dataset;

insert into rpt_dataset_empleado (id_rh_empleado, id_rpt_dataset)
select :id_rh_empleado, dataset.id
from rpt_dataset dataset
where dataset.vista = 'tablero.vw_ds_ejemplo'
on conflict (id_rh_empleado, id_rpt_dataset) do nothing;

commit;
```

Agregar una fila en `rpt_dataset_campo` por cada columna que se quiera mostrar o filtrar. Los tipos admitidos son `text`, `number`, `date` y `currency`.

## Agrupaciones y calculos

Cada campo puede habilitarse de forma independiente para agrupacion o agregacion:

```sql
update rpt_dataset_campo
set agrupable = true,
    agregable = true,
    agregaciones = '["sum", "avg", "count", "max", "min"]'::jsonb
where id_rpt_dataset = :id_rpt_dataset
  and campo = 'importe_total';
```

- `sum` y `avg` deben reservarse para `number` y `currency`.
- `max` y `min` pueden utilizarse con numeros y fechas.
- `count` puede habilitarse para cualquier tipo.
- La funcion PostgreSQL vuelve a validar tanto el campo como la operacion solicitada.

## Validaciones sugeridas

```sql
-- Debe aceptar una vista autorizada existente.
select id, descripcion, vista
from rpt_dataset
where vista like 'tablero.vw_ds_%';

-- Debe rechazar tablas y objetos de otros schemas al insertar o actualizar.
-- Ejecutar solo dentro de una transaccion de prueba y finalizar con rollback.

select json_rpt_dataset_detalle(:id_rh_empleado, :id_rpt_dataset);

select json_rpt_dataset_ejecutar(
    :id_rh_empleado,
    :id_rpt_dataset,
    '{}'::jsonb,
    '[]'::jsonb,
    100,
    0
);
```

## Permisos de base de datos

El rol utilizado por el API necesita `USAGE` sobre `tablero` y `SELECT` sobre cada vista registrada. No se debe conceder `CREATE` al rol de ejecucion del API.
