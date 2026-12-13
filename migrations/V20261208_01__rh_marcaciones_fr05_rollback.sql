-- El rollback elimina los datos almacenados en las columnas nuevas.
begin;
set local lock_timeout = '10s';

drop index ux_nom_dispositivo_registro_origen;

alter table nom_dispositivo_registro
    drop column apertura_puerta,
    drop column persona_desconocida,
    drop column marca_clave,
    drop column marca_huella,
    drop column marca_tarjeta,
    drop column marca_rostro,
    drop column resultado_origen,
    drop column direccion_origen,
    drop column tipo_persona_origen,
    drop column numero_tarjeta_origen,
    drop column nombre_persona_origen,
    drop column numero_persona_origen,
    drop column fecha_registro_origen,
    drop column id_registro_origen;

commit;
