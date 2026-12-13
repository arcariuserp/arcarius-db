/*
    Datos regulatorios COFEPRIS asociados a una mercancia de Carta Porte 3.1.
    La relacion uno a uno conserva una fotografia independiente del catalogo
    de productos utilizado para originar la partida.
*/

create table log_planifica_detalle_cofepris
(
    id bigserial primary key,
    id_log_planifica_detalle bigint not null
        references log_planifica_detalle(id) on delete cascade,
    sector_cofepris varchar(2) not null,
    nombre_ingrediente_activo varchar(1000),
    nom_quimico varchar(150),
    denominacion_generica_prod varchar(50),
    denominacion_distintiva_prod varchar(50),
    fabricante varchar(240),
    fecha_caducidad date,
    lote_medicamento varchar(10),
    forma_farmaceutica varchar(2),
    condiciones_esp_transp varchar(2),
    registro_sanitario_folio_autorizacion varchar(15),
    permiso_importacion varchar(6),
    folio_impo_vucem varchar(25),
    num_cas varchar(15),
    razon_social_emp_imp varchar(80),
    num_reg_san_plag_cofepris varchar(60),
    datos_fabricante varchar(600),
    datos_formulador varchar(600),
    datos_maquilador varchar(600),
    uso_autorizado varchar(1000),
    constraint ux_log_planifica_detalle_cofepris_detalle
        unique (id_log_planifica_detalle),
    constraint ck_log_planifica_detalle_cofepris_sector
        check (sector_cofepris in ('01', '02', '03', '04', '05')),
    constraint ck_log_planifica_detalle_cofepris_forma
        check (forma_farmaceutica is null or forma_farmaceutica in
            ('01', '02', '03', '04', '05', '06', '07', '08', '09', '10',
             '11', '12', '13', '14', '15', '16', '17', '18', '19', '20')),
    constraint ck_log_planifica_detalle_cofepris_condiciones
        check (condiciones_esp_transp is null or condiciones_esp_transp in ('01', '02', '03', '04')),
    constraint ck_log_planifica_detalle_cofepris_sin_pipe
        check (concat_ws('', nombre_ingrediente_activo, nom_quimico,
            denominacion_generica_prod, denominacion_distintiva_prod,
            fabricante, lote_medicamento, registro_sanitario_folio_autorizacion,
            permiso_importacion, folio_impo_vucem, num_cas,
            razon_social_emp_imp, num_reg_san_plag_cofepris, datos_fabricante,
            datos_formulador, datos_maquilador, uso_autorizado) not like '%|%')
);

comment on table log_planifica_detalle_cofepris is
    'Fotografia de los atributos COFEPRIS 3.1 emitidos dentro del nodo Mercancia de Carta Porte.';

