/*
    tabla de productos y servicios del sistema para compras, vender y almacenar
*/

create table inv_producto
(
	id bigserial
		primary key
		constraint uq_inv_producto
			unique,
	id_producto_unidad_entrada integer
		constraint fk_id_producto_unidad_entrada
			references producto_unidad match full,
	factor_conversion numeric default 1 not null
		constraint chk_factor_conversion
			check (factor_conversion >= (1)::numeric),
	tiempo_surtido integer,
	stock_maximo double precision,
	stock_minimo double precision,
	id_costeo integer,
	id_inv_producto_tipo bigint,
	observaciones varchar(255),
	comision numeric,
	descripcion varchar not null,
	id_producto_unidad_salida integer
		constraint fk_id_producto_unidad_salida
			references producto_unidad match full,
	id_catalogo bigint
		constraint fk_id_inv_catalogo
			references inv_catalogo,
	promocion double precision default 0 not null,
	utilidad numeric default 0,
	marca varchar,
	modelo varchar,
	paisorigen varchar,
	puntoventa boolean,
	imagen bytea,
	costo numeric,
	existencia numeric,
	descuento_maximo numeric default 0,
	precio_sugerido numeric default 0,
	id_moneda bigint,
	informacion text,
	puntos numeric default 0 not null,
	imagen_grande bytea,
	id_inv_estatus bigint not null
		constraint fk_id_inv_estatus
			references inv_estatus (id),
	fecha_estatus date,
	duracion integer default 0,
	tipo_duracion integer default 1,
	id_inv_producto_renovacion bigint
		constraint fk_id_inv_producto_renovacion
			references inv_producto,
	costo_produccion numeric default 0 not null,
	id_prd_lineas bigint
		constraint fk_id_prd_lineas
			references prd_lineas (id),
	importacion boolean default false,
	id_producto_padre bigint
		constraint fk_id_inv_producto_padre
			references inv_producto,
	id_con_activo bigint
		constraint fk_id_con_activo
			references con_activo,
	id_inv_almacen_afecta bigint
		constraint fk_id_inv_almacen
			references inv_almacen (id),
	precioabierto boolean default false,
	fecha_inicial date,
	fecha_final date,
	fraccionarancelaria varchar,
	dimensiones varchar,
	relacion_alumno boolean default false,
	acumula boolean default true,
	descripcion_alterna varchar,
	recarga boolean default false,
	periodicidad boolean default false,
	vencimiento boolean default false,
	funcion_vencimiento text,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	anticipo boolean default false,
	ordencompra boolean default false,
	compra boolean default true,
	venta boolean default true,
	serie boolean default false,
	id_inv_ubicacion bigint default 1
		constraint fk_id_inv_ubicacion
			references inv_ubicacion (id) match full,
	id_proveedor bigint
		constraint fk_id_proveedor
			references proveedor match full,
	compra_minima numeric default 0,
	compra_intervalo numeric default 0,
	id_prd_planifica_clasifica bigint
		constraint fk_id_prd_planifica_clasifica
			references prd_planifica_clasifica (id) match full,
	id_cliente bigint
		constraint fk_id_cliente
			references cliente match full,
	numero_parte varchar,
	id_inv_linea bigint
		constraint fk_id_inv_linea
			references inv_linea (id) match full,
	tal_equipo boolean default false,
	ren_equipo boolean default false,
	id_sat_claveprodserv bigint
		constraint fk_id_sat_claveprodserv
			references sat_claveprodserv match full,
	consumo boolean default false,
	id_con_catalogo bigint
		constraint fk_id_con_catalogo
			references con_catalogo match full,
	contenidonacional numeric default 0.00,
	certificado boolean default false,
	id_cc_catalogo bigint
		constraint fk_id_cc_catalogo
			references cc_catalogo (id) match full,
	id_fin_moneda bigint default 101
		constraint fk_id_fin_moneda
			references fin_moneda match full,
	id_sat_fraccionarancelaria bigint
		constraint fk_id_sat_fraccionarancelaria
			references sat_fraccionarancelaria,
	ctrl_pedimento boolean default false,
	ctrl_serie boolean default false,
	ctrl_lote boolean default false,
	ctrl_fecha_fabricacion boolean default false,
	ctrl_fecha_caducidad boolean default false,
	ctrl_fecha_pedimento boolean default false,
	id_fin_agrupador bigint
		constraint fk_id_fin_agrupador
			references fin_agrupador (id),
	id_con_catalogo_venta bigint
		constraint fk_id_con_catalogo_venta
			references con_catalogo,
	id_con_catalogo_costo bigint
		constraint fk_id_con_catalogo_costo
			references con_catalogo,
	refaccion boolean default false,
	combustible boolean default false,
	id_hos_sustancia bigint
		constraint fk_id_hos_sustancia
			references hos_sustancia,
	id_hos_medicamento_grupo bigint
		constraint fk_id_hos_medicamento_grupo
			references hos_sustancia,
	id_hos_medicamento_tipo bigint
		constraint fk_id_hos_medicamento_tipo
			references hos_medicamento_tipo,
	id_hos_medicamento_nivel bigint
		constraint fk_id_hos_medicamento_nivel
			references hos_medicamento_nivel,
	id_hos_medicamento_forma bigint
		constraint fk_id_hos_medicamento_forma
			references hos_medicamento_forma (id),
	id_hos_medicamento_cuadro bigint
		constraint fk_id_hos_medicamento_cuadro
			references hos_medicamento_cuadro (id),
	id_hos_via_administracion bigint
		constraint fk_id_hos_via_administracion
			references hos_via_administracion,
	id_hos_medicamento_titular bigint
		constraint fk_id_hos_medicamento_titular
			references hos_medicamento_titular (id),
	id_hos_medicamento_fabricante bigint
		constraint fk_id_hos_medicamento_fabricante
			references hos_medicamento_fabricante (id),
	id_hos_sistema_organico bigint
		constraint fk_id_hos_sistema_organico
			references hos_sistema_organico (id),
	id_hos_medicamento_clasifica bigint
		constraint fk_id_hos_medicamento_clasifica
			references hos_medicamento_clasifica (id),
	medicamento_descripcion varchar,
	medicamento_registro_ssa varchar,
	medicamento_concentracion varchar,
	medicamento_presentacion varchar,
	medicamento_indicacion varchar,
	medicamento_indicacion_otra varchar,
	medicamento_codigo varchar,
	medicamento_contraindicacion varchar,
	medicamento_distintivo varchar,
	medicamento_controlado boolean default false,
	factor_conversion_sale numeric default 1 not null,
	basecompra boolean default false,
	hora_cargo time default '00:00:00'::time without time zone,
	caracteristica boolean default false,
	division boolean default false,
	kilocalorias numeric default 0.0,
	hidratos numeric default 0.0,
	proteinas numeric default 0.0,
	lipidos numeric default 0.0,
	consumo_directo boolean default false,
	costo_lista numeric default 0.00,
	presentacion numeric default 0.0,
	codigo_compuesto boolean default false,
	fibra numeric default 0.0,
	id_producto_unidad_equivale bigint
		references producto_unidad_equivale (id),
	id_producto_unidad_equivale_detalle_entrada bigint
		references producto_unidad_equivale_detalle (id),
	id_producto_unidad_equivale_detalle_salida bigint
		references producto_unidad_equivale_detalle (id),
	id_producto_unidad_equivale_detalle_producto bigint
		references producto_unidad_equivale_detalle (id),
	codigo_serie boolean default false,
	largo numeric default 0.0,
	ancho numeric default 0.0,
	alto numeric default 0.0,
	peso numeric default 0.0,
	id_producto_unidad_peso bigint
		references producto_unidad,
	volumen numeric default 0.0,
	id_producto_unidad_volumen bigint
		references producto_unidad,
	id_producto_unidad_tamano bigint
		references producto_unidad,
	id_sat_claveprodservcp bigint
		references sat_claveprodservcp,
	id_sat_tipoembalaje bigint
		references sat_tipoembalaje,
	id_sat_materialpeligroso bigint
		references sat_materialpeligroso,
	vitaminaa numeric default 0,
	vitaminac numeric default 0,
	calcio numeric default 0,
	hierro numeric default 0,
	grasassaturadas numeric default 0,
	grasastrans numeric default 0,
	colesterol numeric default 0,
	sal numeric default 0,
	sodio numeric default 0,
	potacio numeric default 0,
	azucares numeric default 0,
	tamanoporcion numeric default 0,
	porcionesenvase numeric default 0,
	cuenta varchar default ''::character varying,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado,
	id_inv_empaque_forma bigint default 1
		references inv_empaque_forma (id),
	id_inv_empaque_material bigint default 1
		references inv_empaque_material (id),
	diametro numeric default 0.00,
	arrendamiento boolean default false
);