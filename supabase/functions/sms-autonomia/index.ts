// Edge Function: sms-autonomia
// Tercer factor para dar autonomía al agente: envía un código de un solo uso por SMS al celular del aprobador
// y lo verifica. Solo esta función (rol service_role) puede registrar la confirmación "sms".
//
// Secrets requeridos (se configuran en Supabase → Edge Functions → Secrets; NUNCA en GitHub):
//   TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN, TWILIO_FROM (número Twilio en formato +1...),
//   TELEFONO_APROBADOR (celular en formato internacional, p. ej. +57...)
// SUPABASE_URL y SUPABASE_SERVICE_ROLE_KEY los inyecta Supabase automáticamente.
//
// POST { "accion": "enviar",    "aprobacion": "A-0021" }
// POST { "accion": "verificar", "aprobacion": "A-0021", "codigo": "482913", "recibido_de": "admin1@any-goods.com" }

import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const MINUTOS_VALIDEZ = 15;
const MAX_INTENTOS = 3;
const REMITENTES_VALIDOS = ["admin1@any-goods.com", "info@any-goods.com"];

const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });

async function sha256(texto: string): Promise<string> {
  const buf = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(texto));
  return Array.from(new Uint8Array(buf)).map((b) => b.toString(16).padStart(2, "0")).join("");
}

function codigoAleatorio(): string {
  const n = crypto.getRandomValues(new Uint32Array(1))[0] % 1_000_000;
  return n.toString().padStart(6, "0");
}

async function solicitudValida(codigo: string) {
  const { data: ap } = await db.from("aprobaciones").select("codigo,titulo,tarea,estado").eq("codigo", codigo).maybeSingle();
  if (!ap || !/^Solicitud de autonom/i.test(ap.titulo)) return { error: "No es una Solicitud de autonomía" };
  if (["rechazada", "expirada"].includes(ap.estado)) return { error: `La solicitud está ${ap.estado}` };
  const { data: conf } = await db.from("confirmaciones_autonomia").select("canal").eq("aprobacion_codigo", codigo);
  const canales = new Set((conf ?? []).map((c) => c.canal));
  if (!canales.has("email_admin1") || !canales.has("email_info")) {
    return { error: "Faltan las aprobaciones por correo de admin1 y/o info" };
  }
  if (canales.has("sms")) return { error: "El SMS ya fue confirmado" };
  return { ap };
}

async function enviar(aprobacion: string) {
  const v = await solicitudValida(aprobacion);
  if ("error" in v) return json({ ok: false, error: v.error }, 400);

  const codigo = codigoAleatorio();
  // Invalida códigos anteriores de esta solicitud y guarda solo el hash del nuevo.
  await db.from("codigos_sms").update({ usado: true }).eq("aprobacion_codigo", aprobacion).eq("usado", false);
  const { error } = await db.from("codigos_sms").insert({
    aprobacion_codigo: aprobacion,
    codigo_hash: await sha256(`${aprobacion}:${codigo}`),
    expira_en: new Date(Date.now() + MINUTOS_VALIDEZ * 60_000).toISOString(),
  });
  if (error) return json({ ok: false, error: error.message }, 500);

  const sid = Deno.env.get("TWILIO_ACCOUNT_SID")!;
  const mensaje =
    `Anygoods: solicitud de autonomia ${aprobacion} (${v.ap.tarea}). ` +
    `Codigo: ${codigo}. Valido ${MINUTOS_VALIDEZ} min. Para aprobar responde el correo con: CODIGO ${aprobacion} ${codigo}. ` +
    `Si no reconoces esto, ignoralo.`;
  const resp = await fetch(`https://api.twilio.com/2010-04-01/Accounts/${sid}/Messages.json`, {
    method: "POST",
    headers: {
      Authorization: "Basic " + btoa(`${sid}:${Deno.env.get("TWILIO_AUTH_TOKEN")}`),
      "Content-Type": "application/x-www-form-urlencoded",
    },
    body: new URLSearchParams({
      To: Deno.env.get("TELEFONO_APROBADOR")!,
      From: Deno.env.get("TWILIO_FROM")!,
      Body: mensaje,
    }),
  });
  if (!resp.ok) return json({ ok: false, error: `Twilio respondió ${resp.status}` }, 502);
  // El código NUNCA se devuelve al agente.
  return json({ ok: true, enviado: true, valido_minutos: MINUTOS_VALIDEZ });
}

async function verificar(aprobacion: string, codigo: string, recibidoDe: string) {
  if (!REMITENTES_VALIDOS.includes((recibidoDe ?? "").toLowerCase())) {
    return json({ ok: false, error: "El código debe venir en un correo de admin1 o info" }, 400);
  }
  const v = await solicitudValida(aprobacion);
  if ("error" in v) return json({ ok: false, error: v.error }, 400);

  const { data: fila } = await db.from("codigos_sms").select("*")
    .eq("aprobacion_codigo", aprobacion).eq("usado", false)
    .order("creado_en", { ascending: false }).limit(1).maybeSingle();
  if (!fila) return json({ ok: false, error: "No hay un código activo; pide uno nuevo" }, 400);
  if (new Date(fila.expira_en) < new Date()) {
    await db.from("codigos_sms").update({ usado: true }).eq("id", fila.id);
    return json({ ok: false, error: "El código expiró; pide uno nuevo" }, 400);
  }
  if (fila.intentos >= MAX_INTENTOS) {
    await db.from("codigos_sms").update({ usado: true }).eq("id", fila.id);
    return json({ ok: false, error: "Demasiados intentos; pide uno nuevo" }, 400);
  }
  const correcto = (await sha256(`${aprobacion}:${String(codigo).trim()}`)) === fila.codigo_hash;
  if (!correcto) {
    await db.from("codigos_sms").update({ intentos: fila.intentos + 1 }).eq("id", fila.id);
    return json({ ok: false, error: "Código incorrecto" }, 400);
  }
  await db.from("codigos_sms").update({ usado: true }).eq("id", fila.id);
  const { error } = await db.from("confirmaciones_autonomia").insert({
    aprobacion_codigo: aprobacion, canal: "sms", confirmado_por: `sms (código enviado en correo de ${recibidoDe})`,
  });
  if (error) return json({ ok: false, error: error.message }, 500);
  await db.from("bitacora").insert({
    agente: "sms-autonomia", accion: "confirmacion_sms", detalle: `SMS verificado para ${aprobacion}`,
  });
  return json({ ok: true, confirmado: true });
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ ok: false, error: "Usa POST" }, 405);
  let body: Record<string, string>;
  try { body = await req.json(); } catch { return json({ ok: false, error: "JSON inválido" }, 400); }
  if (body.accion === "enviar") return enviar(body.aprobacion);
  if (body.accion === "verificar") return verificar(body.aprobacion, body.codigo, body.recibido_de);
  return json({ ok: false, error: "accion debe ser 'enviar' o 'verificar'" }, 400);
});
