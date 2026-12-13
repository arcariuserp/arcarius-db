-- Tabla: cfg_programacion
-- Módulo: Configuración / Automatizaciones
-- Propósito: Programación de tareas recurrentes de Arcarius y JossBot.
-- Estado: REFERENCIA basada en columnas conocidas.

create table cfg_programacion
(
    id bigserial primary key,
    hora varchar(5),
    lunes boolean default false,
    martes boolean default false,
    miercoles boolean default false,
    jueves boolean default false,
    viernes boolean default false,
    sabado boolean default false,
    domingo boolean default false,
    cada_hora boolean default false,
    intervalo_minuto integer,
    activa boolean default true
    -- TODO: agregar columnas restantes de identificación y proceso.
);
