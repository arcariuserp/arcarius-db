/*
    Estructuras de comercio exterior para Carta Porte 3.1.
    Las relaciones y funciones de acceso se despliegan con
    V20260825_12__logistica_cartaporte_comercio_exterior.sql.

    Utiliza los catalogos existentes:
    - sat_regimen_aduanero
    - sat_tipo_materia
    - sat_documento_aduanero
*/

create table log_planifica_regimen_aduanero (
    id bigserial primary key,
    id_log_planifica bigint not null references log_planifica(id) on delete cascade,
    id_sat_regimenaduanero bigint not null references sat_regimen_aduanero(id),
    unique (id_log_planifica, id_sat_regimenaduanero)
);

create table log_planifica_detalle_comercio_exterior (
    id bigserial primary key,
    id_log_planifica_detalle bigint not null references log_planifica_detalle(id) on delete cascade,
    id_sat_tipomateria bigint not null references sat_tipo_materia(id),
    descripcion_materia varchar(50),
    unique (id_log_planifica_detalle),
    check (descripcion_materia is null or descripcion_materia not like '%|%')
);

create table log_planifica_detalle_documentacion_aduanera (
    id bigserial primary key,
    id_log_planifica_detalle bigint not null references log_planifica_detalle(id) on delete cascade,
    id_sat_documentoaduanero bigint not null references sat_documento_aduanero(id),
    num_pedimento varchar(21),
    ident_doc_aduanero varchar(150),
    rfc_impo varchar(13),
    check (ident_doc_aduanero is null or ident_doc_aduanero not like '%|%')
);

-- Funciones expuestas a la API:
-- logistica.get_configuracion_internacional_cartaporte(bigint)
-- logistica.set_configuracion_internacional_cartaporte(bigint, jsonb)
-- logistica.get_comercio_exterior_mercancia(bigint)
-- logistica.set_comercio_exterior_mercancia(bigint, jsonb)
-- logistica.get_estatus_comercio_exterior_cartaporte(bigint)
-- logistica.validar_cartaporte_timbrado(bigint)
