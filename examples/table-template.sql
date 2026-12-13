-- Tabla: nombre_tabla
-- Módulo: nombre_modulo
-- Propósito: Describir la responsabilidad funcional de la tabla.
-- Estado: VERIFICADA | PARCIAL | PROPUESTA | PENDIENTE
-- Relaciones principales:
--   id_tabla_padre -> tabla_padre.id
-- Funciones/triggers asociados:
--   nombre_funcion

create table nombre_tabla
(
    id bigserial primary key
);

-- Índices
-- create index idx_nombre_tabla_campo on nombre_tabla(campo);

-- Comentarios pendientes o reglas de negocio.
