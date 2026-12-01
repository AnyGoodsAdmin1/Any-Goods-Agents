-- Anygoods LLC — Dar autonomía al agente exige TRES confirmaciones:
--   1) correo de admin1@any-goods.com   2) correo de info@any-goods.com
--   3) botón "Aprobar" en Telegram, pulsado por Juan Pablo o Juan Pedro
-- Los chat IDs y números NO se guardan en GitHub: los chats autorizados viven en el secret TELEGRAM_CHAT_IDS
-- de la Edge Function "telegram". Solo esa función (rol service_role) puede registrar la confirmación de Telegram.

create table if not exists public.confirmaciones_autonomia (
  id                bigserial primary key,
  aprobacion_codigo text not null references public.aprobaciones(codigo) on delete cascade,
  canal             text not null check (canal in ('email_admin1','email_info','telegram')),
  confirmado_por    text not null,
  confirmado_en     timestamptz not null default now(),
  unique (aprobacion_codigo, canal)
);

-- Botones de Telegram: cada mensaje lleva un "nonce" aleatorio; aquí solo se guarda su hash.
create table if not exists public.botones_telegram (
  id                bigserial primary key,
  aprobacion_codigo text not null references public.aprobaciones(codigo) on delete cascade,
  nonce_hash        text not null,
  expira_en         timestamptz not null,
  usado             boolean not null default false,
  creado_en         timestamptz not null default now()
);

-- Chats que pulsaron "Iniciar" en el bot (registro informativo; recibir avisos/aprobar exige estar en TELEGRAM_CHAT_IDS).
create table if not exists public.telegram_chats (
  chat_id      bigint primary key,
  nombre       text,
  registrado_en timestamptz not null default now()
);

create or replace function public.validar_confirmacion() returns trigger
language plpgsql set search_path = '' as $$
declare v_titulo text; v_estado text;
begin
  select titulo, estado into v_titulo, v_estado from public.aprobaciones where codigo = new.aprobacion_codigo;
  if v_titulo is null or v_titulo not ilike 'Solicitud de autonom%' then
    raise exception 'Las confirmaciones solo aplican a una "Solicitud de autonomía"';
  end if;
  if v_estado in ('rechazada','expirada') then
    raise exception 'La solicitud % está %', new.aprobacion_codigo, v_estado;
  end if;
  if new.canal = 'email_admin1' and lower(new.confirmado_por) <> 'admin1@any-goods.com' then
    raise exception 'La confirmación email_admin1 debe venir de admin1@any-goods.com';
  end if;
  if new.canal = 'email_info' and lower(new.confirmado_por) <> 'info@any-goods.com' then
    raise exception 'La confirmación email_info debe venir de info@any-goods.com';
  end if;
  if new.canal = 'telegram' and current_user <> 'service_role' then
    raise exception 'La confirmación por Telegram solo puede registrarla la función telegram';
  end if;
  return new;
end; $$;

drop trigger if exists confirmaciones_validar on public.confirmaciones_autonomia;
create trigger confirmaciones_validar before insert or update on public.confirmaciones_autonomia
  for each row execute function public.validar_confirmacion();

create or replace function public.solo_service_role() returns trigger
language plpgsql set search_path = '' as $$
begin
  if current_user <> 'service_role' then
    raise exception 'Solo la función telegram puede manejar esta tabla';
  end if;
  return coalesce(new, old);
end; $$;

drop trigger if exists botones_telegram_guard on public.botones_telegram;
create trigger botones_telegram_guard before insert or update or delete on public.botones_telegram
  for each row execute function public.solo_service_role();
drop trigger if exists telegram_chats_guard on public.telegram_chats;
create trigger telegram_chats_guard before insert or update or delete on public.telegram_chats
  for each row execute function public.solo_service_role();

-- Regla de promoción: hacen falta las 3 confirmaciones.
create or replace function public.bloquear_prohibidos() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.actualizado_en = now();
  if old.nivel = 'prohibido' and new.nivel <> 'prohibido' then
    raise exception 'La tarea % está prohibida para el agente; cambiarla requiere una migración manual de un socio', old.tarea;
  end if;
  if new.nivel = 'prohibido' then
    return new;  -- volver una tarea más restrictiva siempre está permitido
  end if;
  if old.nivel = 'requiere_aprobacion' and new.nivel = 'autonomo' and not exists (
       select 1 from public.aprobaciones a
       where a.tarea = old.tarea
         and a.titulo ilike 'Solicitud de autonom%'
         and a.estado in ('aprobada','ejecutada')
         and (select count(distinct c.canal) from public.confirmaciones_autonomia c
              where c.aprobacion_codigo = a.codigo) = 3) then
    raise exception 'Para volver autónoma la tarea % hacen falta 3 confirmaciones: correo de admin1, correo de info y Telegram', old.tarea;
  end if;
  return new;
end; $$;

alter table public.confirmaciones_autonomia enable row level security;
alter table public.botones_telegram enable row level security;
alter table public.telegram_chats enable row level security;
drop policy if exists socios_leer on public.confirmaciones_autonomia;
create policy socios_leer on public.confirmaciones_autonomia for select to authenticated using (true);
drop policy if exists socios_insert_email on public.confirmaciones_autonomia;
create policy socios_insert_email on public.confirmaciones_autonomia for insert to authenticated
  with check (canal in ('email_admin1','email_info'));
drop policy if exists socios_leer on public.telegram_chats;
create policy socios_leer on public.telegram_chats for select to authenticated using (true);
-- botones_telegram: sin políticas → inaccesible para anon/authenticated.
