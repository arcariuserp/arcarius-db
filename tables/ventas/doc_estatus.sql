/*
    catalogo de estatus de documentos
    Estos estatus funcionan para todos los documentos dentro de arcarius y con ellos
    se siguen los flujos de trabajo de cada documento, 
    por ejemplo: un pedido puede estar en estatus "edicion" y despues pasar a estatus "autorizado" y finalmente a estatus "cerrado"

    catalogo de estatus:
    1	EDICION
    2	APLICADA
    3	CANCELADA
    4	CONVERTIDA
    5	PAGADA
    6	DIVIDIDO
    7	INICIADO
    8	TERMINADO
    9	PRODUCTO TERMINADO
    10	LIBERADA
    11	PAGADA PARCIAL
    12	PRE-CANCELADO
    13	APROBADO
    14	ENTREGADO
    15	CANCELADO
    16	DEVUELTO
    17	CONFIRMADO
    18	CONCILIADO
    19	APLICADO
    20	REVISADO
    21	AUTORIZADO
    22	SOLICITADO
    23	ABIERTO
    24	CERRADO
    25	SUSPENDIDO
    26	IMPORTADO
    27	AUTORIZA PAGO
    28	RECIBIDO
    29	RECHAZAR
    30	SALDOS
    31	ESPERA RESPUESTA
    32	PROCESADO
    33	PAGADA MANUAL
    34	ESCALADO
    35	GENERADO
    36	EN REVISION
    37	AUTORIZADO
    38	PROCESADO
    39	RECHAZADO
    40	EN ESPERA
    41	AGRUPADO
    42	DISTRIBUIDO
    43	SOLUCIONADA
    44	VERIFICADO
    45	ENVIADO
    46	EN STOCK
    47	GANADO
    48	DISPONIBLE
    49	POR HACER
    50	COTIZADO
    51	SUBCONTRATADO
    52	NOTIFICADO
    53	SERVICIO ACEPTADO
    54	ACTIVADO
    55	DESACTIVADO

*/

create table doc_estatus
(
	id bigint not null
		primary key,
	descripcion varchar(25) not null,
	observacion varchar,
	incrementa boolean default false not null,
	solicita boolean default false,
	id_anterior bigint
		constraint fk_id_anterior
			references doc_estatus match full,
	orden integer default 100,
	funcion text,
	edicion boolean default false,
	mantenimiento boolean default false,
	formulario boolean default false,
	icono varchar,
	color varchar default '#0180B7'::character varying,
	sys_autoriza boolean default false
);