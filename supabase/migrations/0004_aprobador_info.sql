-- Anygoods LLC — Cambio de aprobador (decisión de los socios, 2026-12-05)
-- El agente ENVÍA desde admin1@any-goods.com (su buzón de trabajo).
-- El único aprobador por correo pasa a ser info@any-goods.com, un buzón al que el agente NO tiene acceso.
-- Dar autonomía exige ahora 2 confirmaciones: correo de info@any-goods.com + botón Aprobar en Telegram
-- (Juan Pablo o Juan Pedro). La confirmación por correo de admin1 se elimina porque ese buzón lo usa el agente.

-- 1) Solo info@any-goods.com puede aprobar.
create or replace function public.validar_aprobacion() returns trigger
language plpgsql set search_path = '' as $$
declare v_nivel text;
begin
  select nivel into v_nivel from public.permisos_agente where tarea = new.tarea;
  if v_nivel = 'prohibido' then
    raise exception 'La tarea % está prohibida; no puede solicitarse ni aprobarse', new.tarea;
  end if;
  if new.estado = 'aprobada' and coalesce(lower(new.decidida_por), '') <> 'info@any-goods.com' then
    raise exception 'Solo info@any-goods.com puede aprobar';
  end if;
  return new;
end; $$;

-- 2) Confirmaciones de autonomía: solo correo de info + Telegram.
delete from public.confirmaciones_autonomia where canal = 'email_admin1';
alter table public.confirmaciones_autonomia drop constraint if exists confirmaciones_autonomia_canal_check;
alter table public.confirmaciones_autonomia add constraint confirmaciones_autonomia_canal_check
  check (canal in ('email_info','telegram'));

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
  if new.canal = 'email_info' and lower(new.confirmado_por) <> 'info@any-goods.com' then
    raise exception 'La confirmación email_info debe venir de info@any-goods.com';
  end if;
  if new.canal = 'telegram' and current_user <> 'service_role' then
    raise exception 'La confirmación por Telegram solo puede registrarla la función telegram';
  end if;
  return new;
end; $$;

-- 3) Promoción a autónomo: hacen falta las 2 confirmaciones (info + Telegram) y la aprobación de info.
create or replace function public.bloquear_prohibidos() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.actualizado_en = now();
  if old.nivel = 'prohibido' and new.nivel <> 'prohibido' then
    raise exception 'La tarea % está prohibida para el agente; cambiarla requiere una migración manual de un socio', old.tarea;
  end if;
  if new.nivel = 'prohibido' then
    return new;
  end if;
  if old.nivel = 'requiere_aprobacion' and new.nivel = 'autonomo' and not exists (
       select 1 from public.aprobaciones a
       where a.tarea = old.tarea
         and a.titulo ilike 'Solicitud de autonom%'
         and a.estado in ('aprobada','ejecutada')
         and lower(a.decidida_por) = 'info@any-goods.com'
         and (select count(distinct c.canal) from public.confirmaciones_autonomia c
              where c.aprobacion_codigo = a.codigo and c.canal in ('email_info','telegram')) = 2) then
    raise exception 'Para volver autónoma la tarea % hacen falta 2 confirmaciones: correo de info@any-goods.com y botón de Telegram', old.tarea;
  end if;
  return new;
end; $$;

-- 4) Textos de permisos.
update public.permisos_agente set descripcion = 'Enviar el resumen y la bandeja de aprobación a info@any-goods.com (desde admin1@any-goods.com)'
  where tarea = 'enviar_resumen_a_admin';
update public.permisos_agente set descripcion = 'Cambiar su propia tabla de permisos (nunca; la autonomía se da con info@any-goods.com + Telegram)'
  where tarea = 'modificar_sus_permisos';
