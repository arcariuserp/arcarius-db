-- Tabla: rpt_tablero
-- Módulo: Dashboard
-- Propósito: Cabecera de un tablero funcional de Arcarius.
-- Estado: EJEMPLO. Sustituir por el DDL real obtenido de PostgreSQL.

create table rpt_tablero
(
    id bigserial primary key,
    nombre varchar(150) not null,
    descripcion varchar,
    activo boolean default true
);

comment on table rpt_tablero is
'Cabecera de tableros como Ventas, Compras, Inventarios o Recursos Humanos.';
