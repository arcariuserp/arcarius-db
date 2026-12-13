-- Funciones demo: DashboardViewer
-- Schema: tablero
-- Proposito:
--   Datos mock para validar el motor de tableros dinamicos mientras no exista
--   DDL verificado de ventas, clientes, productos, sucursales y cuentas por cobrar.
--
-- Uso en configuracion:
--   rpt_tablero_filtro_origen.parametros:
--     {"funcion_opciones": "tablero.dashboard_demo_anios_opciones"}
--     {"funcion_opciones": "tablero.dashboard_demo_sucursales_opciones"}
--
--   rpt_tablero_detalle.configuracion:
--     {"funcion_datos": "tablero.dashboard_demo_ventas_mensuales", "tipo": "column"}
--     {"funcion_datos": "tablero.dashboard_demo_top_productos", "tipo": "bar"}
--     {"funcion_datos": "tablero.dashboard_demo_clientes_frecuentes", "tipo": "table"}
--     {"funcion_datos": "tablero.dashboard_demo_cuentas_cobrar", "tipo": "card"}

create schema if not exists tablero;

create or replace function tablero.dashboard_demo_anios_opciones(
    p_numero_credencial integer,
    p_id_tablero bigint,
    p_filter_id text,
    p_dependent_filters jsonb default '{}'::jsonb
)
returns jsonb
language sql
stable
as $$
    select jsonb_build_array(
        jsonb_build_object('value', 2024, 'label', '2024'),
        jsonb_build_object('value', 2025, 'label', '2025'),
        jsonb_build_object('value', 2026, 'label', '2026')
    );
$$;

create or replace function tablero.dashboard_demo_sucursales_opciones(
    p_numero_credencial integer,
    p_id_tablero bigint,
    p_filter_id text,
    p_dependent_filters jsonb default '{}'::jsonb
)
returns jsonb
language sql
stable
as $$
    select jsonb_build_array(
        jsonb_build_object('value', 1, 'label', 'Matriz'),
        jsonb_build_object('value', 2, 'label', 'Sucursal Norte'),
        jsonb_build_object('value', 3, 'label', 'Sucursal Sur')
    );
$$;

create or replace function tablero.dashboard_demo_ventas_mensuales(
    p_numero_credencial integer,
    p_id_tablero bigint,
    p_id_widget bigint,
    p_filters jsonb default '{}'::jsonb
)
returns jsonb
language sql
stable
as $$
    select jsonb_build_object(
        'type', 'column',
        'xField', 'descripcion',
        'yField', 'valor',
        'seriesField', 'serie',
        'rows', jsonb_build_array(
            jsonb_build_object('serie', '2025', 'descripcion', 'Ene', 'valor', 125000),
            jsonb_build_object('serie', '2025', 'descripcion', 'Feb', 'valor', 132500),
            jsonb_build_object('serie', '2025', 'descripcion', 'Mar', 'valor', 148250),
            jsonb_build_object('serie', '2026', 'descripcion', 'Ene', 'valor', 141000),
            jsonb_build_object('serie', '2026', 'descripcion', 'Feb', 'valor', 159900),
            jsonb_build_object('serie', '2026', 'descripcion', 'Mar', 'valor', 171200)
        ),
        'filtersEcho', coalesce(p_filters, '{}'::jsonb)
    );
$$;

create or replace function tablero.dashboard_demo_top_productos(
    p_numero_credencial integer,
    p_id_tablero bigint,
    p_id_widget bigint,
    p_filters jsonb default '{}'::jsonb
)
returns jsonb
language sql
stable
as $$
    select jsonb_build_object(
        'type', 'bar',
        'xField', 'valor',
        'yField', 'descripcion',
        'rows', jsonb_build_array(
            jsonb_build_object('descripcion', 'Producto A', 'valor', 320),
            jsonb_build_object('descripcion', 'Producto B', 'valor', 285),
            jsonb_build_object('descripcion', 'Producto C', 'valor', 248),
            jsonb_build_object('descripcion', 'Producto D', 'valor', 216),
            jsonb_build_object('descripcion', 'Producto E', 'valor', 190)
        ),
        'filtersEcho', coalesce(p_filters, '{}'::jsonb)
    );
$$;

create or replace function tablero.dashboard_demo_clientes_frecuentes(
    p_numero_credencial integer,
    p_id_tablero bigint,
    p_id_widget bigint,
    p_filters jsonb default '{}'::jsonb
)
returns jsonb
language sql
stable
as $$
    select jsonb_build_object(
        'type', 'table',
        'columns', jsonb_build_array(
            jsonb_build_object('field', 'cliente', 'label', 'Cliente'),
            jsonb_build_object('field', 'documentos', 'label', 'Documentos'),
            jsonb_build_object('field', 'importe', 'label', 'Importe')
        ),
        'rows', jsonb_build_array(
            jsonb_build_object('cliente', 'Cliente frecuente 1', 'documentos', 18, 'importe', 98500),
            jsonb_build_object('cliente', 'Cliente frecuente 2', 'documentos', 15, 'importe', 87300),
            jsonb_build_object('cliente', 'Cliente frecuente 3', 'documentos', 12, 'importe', 72100)
        ),
        'filtersEcho', coalesce(p_filters, '{}'::jsonb)
    );
$$;

create or replace function tablero.dashboard_demo_cuentas_cobrar(
    p_numero_credencial integer,
    p_id_tablero bigint,
    p_id_widget bigint,
    p_filters jsonb default '{}'::jsonb
)
returns jsonb
language sql
stable
as $$
    select jsonb_build_object(
        'type', 'card',
        'value', 426350.75,
        'label', 'Cuentas por cobrar',
        'format', 'currency',
        'trend', jsonb_build_object('value', 8.4, 'direction', 'up'),
        'filtersEcho', coalesce(p_filters, '{}'::jsonb)
    );
$$;

comment on function tablero.dashboard_demo_anios_opciones(integer, bigint, text, jsonb) is
'Opciones mock de anios para DashboardViewer.';

comment on function tablero.dashboard_demo_sucursales_opciones(integer, bigint, text, jsonb) is
'Opciones mock de sucursales para DashboardViewer.';

comment on function tablero.dashboard_demo_ventas_mensuales(integer, bigint, bigint, jsonb) is
'Datos mock de ventas mensuales comparadas por anio.';

comment on function tablero.dashboard_demo_top_productos(integer, bigint, bigint, jsonb) is
'Datos mock de top productos vendidos.';

comment on function tablero.dashboard_demo_clientes_frecuentes(integer, bigint, bigint, jsonb) is
'Datos mock de clientes frecuentes.';

comment on function tablero.dashboard_demo_cuentas_cobrar(integer, bigint, bigint, jsonb) is
'Datos mock de cuentas por cobrar.';
