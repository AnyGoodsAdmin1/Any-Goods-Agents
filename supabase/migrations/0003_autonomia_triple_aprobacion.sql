-- Anygoods LLC — Dar autonomía al agente exige TRES confirmaciones:
--   1) correo de admin1@any-goods.com   2) correo de info@any-goods.com   3) código por SMS al celular del aprobador
-- El número de celular NO se guarda en la base de datos ni en GitHub: vive como secret de la Edge Function (TELEFONO_APROBADOR).

create table if not exists public.confirmaciones_autonomia (
  id                bigserial primary key,
  aprobacion_codigo text not null references public.aprobaciones(codigo) on delete cascade,
  canal             text not null check (canal in ('email_admin1','email_info','sms')),
  confirmado_por    text not null,
  confirmado_en     timestamptz not null default now(),
  unique (aprobacion_codigo, canal)
);

-- Códigos SMS: solo se guarda el hash (SHA-256), nunca el código en claro.
create table if not exists public.codigos_sms (
  id                bigserial primary key,
  aprobacion_codigo text not null references public.aprobaciones(codigo) on delete cascade,
  codigo_hash       text not null,
  expira_en         timestamptz not null,
  intentos          int not null default 0,
  usado             boolean not null default false,
  creado_en         timestamptz not null default now()
);

-- Reglas de cada confirmación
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
  -- El SMS solo lo puede registrar la Edge Function (rol service_role), tras verificar el código.
  if new.canal = 'sms' and current_user <> 'service_role' then
    raise exception 'La confirmación por SMS solo puede registrarla la función sms-autonomia';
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
    raise exception 'Solo la función sms-autonomia puede manejar códigos SMS';
  end if;
  return coalesce(new, old);
end; $$;

drop trigger if exists codigos_sms_guard on public.codigos_sms;
create trigger codigos_sms_guard before insert or update or delete on public.codigos_sms
  for each row execute function public.solo_service_role();

-- Nueva regla de promoción: hacen falta las 3 confirmaciones.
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
    raise exception 'Para volver autónoma la tarea % hacen falta 3 confirmaciones: correo de admin1, correo de info y código SMS', old.tarea;
  end if;
  return new;
end; $$;

-- RLS: los usuarios normales pueden ver las confirmaciones, pero nadie (salvo service_role) puede tocar los códigos.
alter table public.confirmaciones_autonomia enable row level security;
alter table public.codigos_sms enable row level security;
drop policy if exists socios_leer on public.confirmaciones_autonomia;
create policy socios_leer on public.confirmaciones_autonomia for select to authenticated using (true);
drop policy if exists socios_insert_email on public.confirmaciones_autonomia;
create policy socios_insert_email on public.confirmaciones_autonomia for insert to authenticated
  with check (canal in ('email_admin1','email_info'));
-- codigos_sms: sin políticas → inaccesible para anon/authenticated.
