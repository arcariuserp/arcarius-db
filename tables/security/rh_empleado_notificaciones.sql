/*
tabal de configuracion de notificaciones para empleados con respecto a odometro, licencia, extintor, seguros y tramite
*/

create table if not exists rh_empleado_notificaciones(
    id bigserial not null primary key,
    id_rh_empleado bigint not null references rh_empleado(id),
    odometro boolean default false,
    licencia boolean default false,
    extintor boolean default false,
    seguros boolean default false,
    tramite boolean default false
);