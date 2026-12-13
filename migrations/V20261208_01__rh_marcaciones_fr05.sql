-- PostgreSQL 13+. Datos de origen de las marcaciones de terminales FR05.
begin;
set local lock_timeout = '10s';

alter table nom_dispositivo_registro
    add column id_registro_origen bigint,
    add column fecha_registro_origen timestamptz,
    add column numero_persona_origen text,
    add column nombre_persona_origen text,
    add column numero_tarjeta_origen text,
    add column tipo_persona_origen smallint,
    add column direccion_origen smallint,
    add column resultado_origen smallint,
    add column marca_rostro boolean,
    add column marca_tarjeta boolean,
    add column marca_huella boolean,
    add column marca_clave boolean,
    add column persona_desconocida boolean,
    add column apertura_puerta boolean;

comment on column nom_dispositivo_registro.id_registro_origen is
    'ID devuelto por el dispositivo (id); no corresponde al ID interno de Arcarius.';
comment on column nom_dispositivo_registro.fecha_registro_origen is
    'Instante original del dispositivo (createTime, Unix ms), sin cambiar el significado de registro.';
comment on column nom_dispositivo_registro.direccion_origen is
    'direction: NULL no informado, 0 sin tipo, 1 entrada, 2 salida a comida, 3 regreso de comida, 4 salida.';
comment on column nom_dispositivo_registro.resultado_origen is
    'resultFlag: 1 reconocimiento exitoso, 2 fallido, 3 autoridad insuficiente. NULL no informado.';

-- Incluye el instante para distinguir IDs reutilizados tras reiniciar el contador del terminal.
-- Las filas historicas, sin datos de origen, quedan fuera del indice.
create unique index ux_nom_dispositivo_registro_origen
    on nom_dispositivo_registro (id_nom_dispositivo, id_registro_origen, fecha_registro_origen)
    where id_registro_origen is not null and fecha_registro_origen is not null;

commit;
