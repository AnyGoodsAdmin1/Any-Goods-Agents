-- Anygoods LLC — Bandeja de aprobación, escalera de autonomía y bitácora de actividad.
-- Aprobador único: admin1@any-goods.com

-- ───────────────────────── PERMISOS DEL AGENTE (escalera de autonomía) ─────────────────────────
-- nivel:
--   autonomo            → el agente lo hace solo y lo reporta en el resumen diario
--   requiere_aprobacion → el agente lo prepara y pide aprobación por correo a admin1@any-goods.com
--   prohibido           → el agente NUNCA lo hace. Solo un socio puede cambiarlo, manualmente (no el agente).
create table if not exists public.permisos_agente (
  tarea             text primary key,
  nivel             text not null check (nivel in ('autonomo','requiere_aprobacion','prohibido')),
  descripcion       text not null,
  aprobaciones_seguidas int not null default 0,   -- aprobaciones consecutivas sin rechazo
  rechazos_total    int not null default 0,
  umbral_promocion  int not null default 20,      -- al llegar aquí el agente puede pedir más autonomía
  aprobado_por      text,
  actualizado_en    timestamptz not null default now()
);

insert into public.permisos_agente (tarea, nivel, descripcion) values
  -- Autónomo desde el día 1
  ('buscar_marcas_web',           'autonomo', 'Buscar marcas candidatas en internet (sin herramientas pagas)'),
  ('consultar_amazon_publico',    'autonomo', 'Ver amazon.com como cualquier comprador, sin iniciar sesión (nunca Seller Central)'),
  ('investigar_marcas',           'autonomo', 'Investigar marcas, su presencia en Amazon y calificarlas'),
  ('buscar_contactos_publicos',   'autonomo', 'Encontrar contactos publicados (web, LinkedIn, prensa)'),
  ('calcular_rentabilidad',       'autonomo', 'Estimar márgenes, ROI y precio de compra máximo'),
  ('actualizar_crm',              'autonomo', 'Crear y actualizar registros en Supabase'),
  ('crear_borradores_correo',     'autonomo', 'Redactar borradores de correo (sin enviarlos)'),
  ('enviar_resumen_a_admin',      'autonomo', 'Enviar el resumen y la bandeja de aprobación a admin1@any-goods.com'),
  ('notificar_telegram_socios',   'autonomo', 'Avisar por Telegram a los socios de aprobaciones, preguntas, sugerencias y problemas'),
  ('enviar_seguimientos_aprobados','autonomo','Enviar los seguimientos de una secuencia ya aprobada; se detiene si la marca responde'),
  ('analizar_datos_entregados',   'autonomo', 'Analizar datos de Amazon que los socios entregan y producir informes y recomendaciones'),
  ('solicitar_informacion_a_socios','autonomo','Pedir a los socios datos que solo ellos pueden consultar en Seller Central'),
  -- Requiere aprobación al inicio (puede ganar autonomía)
  ('enviar_primer_correo_marca',  'requiere_aprobacion', 'Enviar el primer correo (y su secuencia) a una marca'),
  ('responder_a_marca',           'requiere_aprobacion', 'Responder un correo entrante de una marca'),
  ('contactar_distribuidor',      'requiere_aprobacion', 'Escribir a un distribuidor para abrir cuenta'),
  ('enviar_propuesta_marca',      'requiere_aprobacion', 'Enviar una propuesta comercial (sin aceptar términos)'),
  ('agendar_llamada',             'requiere_aprobacion', 'Proponer horarios de llamada a una marca'),
  ('proponer_tarea_nueva',        'requiere_aprobacion', 'Proponer una tarea nueva que hoy no está en esta tabla'),
  -- Prohibido (nunca, sin importar el historial)
  ('aceptar_precios_o_terminos',  'prohibido', 'Aceptar precios, descuentos, MOQ, exclusividad o cualquier término comercial'),
  ('firmar_o_comprometer',        'prohibido', 'Firmar contratos, cartas de intención u órdenes de compra'),
  ('acceso_seller_central',       'prohibido', 'Entrar, consultar o conectarse a Seller Central, a la cuenta de vendedor o a sus APIs, ni siquiera para leer'),
  ('cambios_en_amazon',           'prohibido', 'Cambiar cualquier cosa en Amazon: configuración, precios, listings, PPC, envíos, usuarios'),
  ('configuracion_correo',        'prohibido', 'Cambiar configuración de correo, dominios, DNS, reenvíos o filtros'),
  ('cuentas_bancarias_y_pagos',   'prohibido', 'Acceder o mover dinero, pagos, tarjetas o cuentas bancarias'),
  ('credenciales_y_accesos',      'prohibido', 'Crear, cambiar o compartir contraseñas, llaves de API o permisos de usuarios'),
  ('modificar_sus_permisos',      'prohibido', 'Cambiar su propia tabla de permisos (solo con aprobación de admin1)')
on conflict (tarea) do nothing;

-- Candado: una tarea 'prohibido' no puede cambiarse por una actualización normal.
-- Para cambiarla, un socio debe escribir una nueva migración a propósito.
create or replace function public.bloquear_prohibidos() returns trigger
language plpgsql set search_path = '' as $$
begin
  if old.nivel = 'prohibido' and new.nivel <> 'prohibido' then
    raise exception 'La tarea % está prohibida para el agente; cambiarla requiere una migración manual de un socio', old.tarea;
  end if;
  if new.nivel = 'prohibido' and old.nivel <> 'prohibido' then
    return new;  -- volver una tarea más restrictiva siempre está permitido
  end if;
  if old.nivel = 'requiere_aprobacion' and new.nivel = 'autonomo' and not exists (
       select 1 from public.aprobaciones a
       where a.tarea = old.tarea and a.estado in ('aprobada','ejecutada')
         and a.titulo ilike 'Solicitud de autonom%'
         and lower(a.decidida_por) = 'admin1@any-goods.com') then
    raise exception 'Para volver autónoma la tarea % hace falta una "Solicitud de autonomía" aprobada por admin1', old.tarea;
  end if;
  new.actualizado_en = now();
  return new;
end; $$;

drop trigger if exists permisos_candado on public.permisos_agente;
create trigger permisos_candado before update on public.permisos_agente
  for each row execute function public.bloquear_prohibidos();

-- ───────────────────────── BANDEJA DE APROBACIÓN ─────────────────────────
create table if not exists public.aprobaciones (
  num           bigserial unique,
  codigo        text generated always as ('A-' || lpad(num::text, 4, '0')) stored primary key,
  tarea         text not null references public.permisos_agente(tarea),
  marca_id      uuid references public.marcas(id) on delete set null,
  titulo        text not null,              -- una línea: "Primer correo a Acme Snacks (CEO John Doe)"
  detalle       text,                       -- lo que verá el aprobador: correo completo, razones, evidencia
  payload       jsonb,                      -- datos para ejecutar: destinatario, asunto, cuerpo, gmail_draft_id...
  estado        text not null default 'pendiente'
                  check (estado in ('pendiente','aprobada','rechazada','cambios_pedidos','expirada','ejecutada','error')),
  solicitada_en timestamptz not null default now(),
  enviada_en_resumen timestamptz,           -- cuándo se incluyó en un correo a admin1
  decidida_en   timestamptz,
  decidida_por  text,                       -- debe ser admin1@any-goods.com
  comentario    text,                       -- instrucciones del aprobador ("cambia el asunto", motivo de rechazo)
  ejecutada_en  timestamptz,
  resultado     text
);
create index if not exists aprobaciones_estado_idx on public.aprobaciones (estado);

-- Solo se pueden aprobar tareas que NO estén prohibidas.
create or replace function public.validar_aprobacion() returns trigger
language plpgsql set search_path = '' as $$
declare v_nivel text;
begin
  select nivel into v_nivel from public.permisos_agente where tarea = new.tarea;
  if v_nivel = 'prohibido' then
    raise exception 'La tarea % está prohibida; no puede solicitarse ni aprobarse', new.tarea;
  end if;
  if new.estado = 'aprobada' and coalesce(lower(new.decidida_por), '') <> 'admin1@any-goods.com' then
    raise exception 'Solo admin1@any-goods.com puede aprobar';
  end if;
  return new;
end; $$;

drop trigger if exists aprobaciones_validar on public.aprobaciones;
create trigger aprobaciones_validar before insert or update on public.aprobaciones
  for each row execute function public.validar_aprobacion();

-- ───────────────────────── SOLICITUDES DE INFORMACIÓN A LOS SOCIOS ─────────────────────────
-- Los agentes NO acceden a Seller Central. Si necesitan un dato de la cuenta, lo piden aquí;
-- un socio lo consulta personalmente y responde por correo ("RESPUESTA I-0003 ...").
create table if not exists public.solicitudes_informacion (
  num           bigserial unique,
  codigo        text generated always as ('I-' || lpad(num::text, 4, '0')) stored primary key,
  agente        text not null,
  marca_id      uuid references public.marcas(id) on delete set null,
  pregunta      text not null,               -- qué dato se necesita, concreto
  para_que      text,                        -- por qué lo necesita el agente
  donde_buscar  text,                        -- guía para el socio: menú de Seller Central / reporte a descargar
  estado        text not null default 'pendiente'
                  check (estado in ('pendiente','respondida','no_disponible','cancelada')),
  solicitada_en timestamptz not null default now(),
  respuesta     text,
  respondida_por text,                       -- admin1@any-goods.com o info@any-goods.com
  respondida_en timestamptz
);
create index if not exists solicitudes_estado_idx on public.solicitudes_informacion (estado);

-- ───────────────────────── BITÁCORA (todo lo que hace el agente) ─────────────────────────
create table if not exists public.bitacora (
  id        bigserial primary key,
  fecha     timestamptz not null default now(),
  agente    text not null,
  tarea     text,                         -- referencia a permisos_agente.tarea
  accion    text not null,
  detalle   text,
  marca_id  uuid references public.marcas(id) on delete set null
);
create index if not exists bitacora_fecha_idx on public.bitacora (fecha desc);

-- ───────────────────────── Seguridad (RLS) ─────────────────────────
do $$
declare t text;
begin
  foreach t in array array['permisos_agente','aprobaciones','solicitudes_informacion','bitacora'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists socios_todo on public.%I', t);
    execute format('create policy socios_todo on public.%I for all to authenticated using (true) with check (true)', t);
  end loop;
end $$;
