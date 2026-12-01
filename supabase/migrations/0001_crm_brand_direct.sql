-- Anygoods LLC — CRM de Brand Direct
-- Tablas: marcas, contactos, interacciones (outreach), acuerdos, productos, distribuidores, tareas.

create extension if not exists "pgcrypto";

-- ───────────────────────── MARCAS ─────────────────────────
create table if not exists public.marcas (
  id                   uuid primary key default gen_random_uuid(),
  nombre               text not null,
  sitio_web            text,
  categoria            text,
  pais                 text default 'US',
  fuente               text,                -- cómo la encontramos: SmartScout, Keepa, feria, Faire, referido...
  -- Presencia en Amazon
  amazon_storefront    text,
  num_asins            int,
  ventas_mensuales_est numeric,              -- USD/mes estimado (indicar fuente en notas)
  num_vendedores_prom  numeric,              -- vendedores promedio por listing
  amazon_vende         boolean,              -- ¿Amazon (1P) vende en sus listings?
  problemas_detectados text[],               -- ['precio bajo MAP','listing pobre','sin A+','quiebres de stock'...]
  -- Calificación
  puntaje              int check (puntaje between 0 and 100),
  margen_est_pct       numeric,
  roi_est_pct          numeric,
  -- Embudo
  estado               text not null default 'prospecto'
                         check (estado in ('prospecto','investigada','calificada','contactada','en_conversacion',
                                           'negociando','cerrada_ganada','cerrada_perdida','descartada','en_pausa')),
  no_contactar         boolean not null default false,
  responsable          text,                -- Juan Pablo, Juan Pedro, Simón, Sebastián
  proxima_accion       text,
  proxima_accion_fecha date,
  notas                text,
  creado_en            timestamptz not null default now(),
  actualizado_en       timestamptz not null default now()
);
create unique index if not exists marcas_nombre_unq on public.marcas (lower(nombre));
create index if not exists marcas_estado_idx on public.marcas (estado);

-- ───────────────────────── CONTACTOS ─────────────────────────
create table if not exists public.contactos (
  id               uuid primary key default gen_random_uuid(),
  marca_id         uuid not null references public.marcas(id) on delete cascade,
  nombre           text,
  cargo            text,                 -- Founder, CEO, VP Sales, E-commerce Manager...
  email            text,
  email_verificado boolean default false,
  telefono         text,
  linkedin         text,
  es_decisor       boolean default false,
  no_contactar     boolean not null default false,
  notas            text,
  creado_en        timestamptz not null default now()
);
create index if not exists contactos_marca_idx on public.contactos (marca_id);

-- ───────────────────────── INTERACCIONES (outreach) ─────────────────────────
create table if not exists public.interacciones (
  id            uuid primary key default gen_random_uuid(),
  marca_id      uuid not null references public.marcas(id) on delete cascade,
  contacto_id   uuid references public.contactos(id) on delete set null,
  canal         text not null check (canal in ('email','linkedin','telefono','formulario_web','feria','reunion','otro')),
  direccion     text not null default 'saliente' check (direccion in ('saliente','entrante')),
  paso_secuencia int,                    -- 1 = primer correo, 2 = seguimiento 1, ...
  asunto        text,
  resumen       text,
  estado        text not null default 'borrador'
                  check (estado in ('borrador','enviado','respondido','sin_respuesta','rebotado','rechazado')),
  gmail_draft_id text,
  fecha         timestamptz not null default now(),
  creado_por    text                     -- agente o socio
);
create index if not exists interacciones_marca_idx on public.interacciones (marca_id);

-- ───────────────────────── ACUERDOS ─────────────────────────
create table if not exists public.acuerdos (
  id                    uuid primary key default gen_random_uuid(),
  marca_id              uuid not null references public.marcas(id) on delete cascade,
  tipo                  text check (tipo in ('distribuidor_exclusivo','distribuidor_autorizado','wholesale','consignacion','otro')),
  etapa                 text not null default 'propuesta'
                          check (etapa in ('propuesta','negociacion','contrato_enviado','firmado','activo','terminado','perdido')),
  exclusividad          boolean default false,
  territorio            text default 'Amazon US',
  descuento_sobre_msrp  numeric,          -- % de descuento sobre precio de venta sugerido
  map_usd_nota          text,
  moq_usd               numeric,          -- pedido mínimo
  terminos_pago         text,             -- Net 30, prepago, etc.
  compra_inicial_usd    numeric,
  carta_autorizacion    boolean default false,  -- Letter of Authorization recibida
  fecha_inicio          date,
  fecha_fin             date,
  notas                 text,
  creado_en             timestamptz not null default now(),
  actualizado_en        timestamptz not null default now()
);

-- ───────────────────────── PRODUCTOS ─────────────────────────
create table if not exists public.productos (
  id               uuid primary key default gen_random_uuid(),
  marca_id         uuid references public.marcas(id) on delete cascade,
  asin             text,
  upc              text,
  sku              text,
  titulo           text,
  precio_venta     numeric,
  costo_unitario   numeric,
  tarifa_fba_est   numeric,
  comision_ref_est numeric,
  ventas_mes_est   int,
  bsr              int,
  num_vendedores   int,
  margen_pct       numeric,
  roi_pct          numeric,
  restringido      boolean,               -- ¿requiere ungating?
  notas            text,
  actualizado_en   timestamptz not null default now()
);
create unique index if not exists productos_asin_unq on public.productos (asin) where asin is not null;

-- ───────────────────────── DISTRIBUIDORES / PROVEEDORES WHOLESALE ─────────────────────────
create table if not exists public.distribuidores (
  id            uuid primary key default gen_random_uuid(),
  nombre        text not null,
  sitio_web     text,
  categorias    text[],
  marcas_que_maneja text[],
  contacto      text,
  email         text,
  telefono      text,
  moq_usd       numeric,
  estado        text not null default 'prospecto'
                  check (estado in ('prospecto','contactado','cuenta_abierta','activo','descartado')),
  notas         text,
  creado_en     timestamptz not null default now()
);

-- ───────────────────────── TAREAS ─────────────────────────
create table if not exists public.tareas (
  id           uuid primary key default gen_random_uuid(),
  marca_id     uuid references public.marcas(id) on delete cascade,
  titulo       text not null,
  responsable  text,
  vence        date,
  hecha        boolean not null default false,
  creado_en    timestamptz not null default now()
);

-- ───────────────────────── updated_at automático ─────────────────────────
create or replace function public.set_actualizado_en() returns trigger
language plpgsql set search_path = '' as $$
begin new.actualizado_en = now(); return new; end; $$;

drop trigger if exists marcas_upd on public.marcas;
create trigger marcas_upd before update on public.marcas
  for each row execute function public.set_actualizado_en();
drop trigger if exists acuerdos_upd on public.acuerdos;
create trigger acuerdos_upd before update on public.acuerdos
  for each row execute function public.set_actualizado_en();
drop trigger if exists productos_upd on public.productos;
create trigger productos_upd before update on public.productos
  for each row execute function public.set_actualizado_en();

-- ───────────────────────── Vista del embudo ─────────────────────────
create or replace view public.v_embudo with (security_invoker = true) as
select estado, count(*) as marcas, round(avg(puntaje)) as puntaje_prom
from public.marcas group by estado;

-- ───────────────────────── Seguridad (RLS) ─────────────────────────
-- Solo usuarios autenticados (los 4 socios) pueden leer/escribir. Nada público.
do $$
declare t text;
begin
  foreach t in array array['marcas','contactos','interacciones','acuerdos','productos','distribuidores','tareas'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists socios_todo on public.%I', t);
    execute format('create policy socios_todo on public.%I for all to authenticated using (true) with check (true)', t);
  end loop;
end $$;
