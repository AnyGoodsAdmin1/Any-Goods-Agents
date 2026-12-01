// Edge Function: telegram
// 1) Avisos a los socios (aprobaciones, preguntas, sugerencias, problemas).
// 2) Tercer factor para dar autonomía: mensaje con botones [Aprobar] [Rechazar] a Juan Pablo y Juan Pedro;
//    basta con que uno de los dos pulse Aprobar.
// 3) Webhook de Telegram: recibe los botones pulsados y los "Iniciar" (/start).
//
// Despliegue: con verificación JWT desactivada (Telegram no envía JWT). Por eso la función se protege así:
//   - Llamadas de los agentes: deben traer la cabecera `apikey` igual a SUPABASE_ANON_KEY.
//   - Llamadas de Telegram: deben traer la cabecera X-Telegram-Bot-Api-Secret-Token igual a TELEGRAM_WEBHOOK_SECRET.
//
// Secrets (Supabase → Edge Functions → Secrets; nunca en GitHub):
//   TELEGRAM_BOT_TOKEN      → token de @BotFather
//   TELEGRAM_CHAT_IDS       → chat IDs de Juan Pablo y Juan Pedro, separados por coma (reciben avisos y pueden aprobar)
//   TELEGRAM_WEBHOOK_SECRET → texto aleatorio largo (lo verifica Telegram en cada llamada)
// SUPABASE_URL, SUPABASE_ANON_KEY y SUPABASE_SERVICE_ROLE_KEY los inyecta Supabase.
//
// Acciones de los agentes (POST JSON):
//   { "accion": "enviar", "tipo": "aprobacion|pregunta|sugerencia|problema", "titulo": "...", "detalle": "...", "codigo": "A-0012" }
//   { "accion": "solicitar_autonomia", "aprobacion": "A-0021" }
//   { "accion": "ver_chats" }            → quién pulsó "Iniciar" (para configurar TELEGRAM_CHAT_IDS)
//   { "accion": "configurar_webhook" }   → registra esta función como webhook del bot (una sola vez)

import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const TOKEN = Deno.env.get("TELEGRAM_BOT_TOKEN") ?? "";
const API = `https://api.telegram.org/bot${TOKEN}`;
const WEBHOOK_SECRET = Deno.env.get("TELEGRAM_WEBHOOK_SECRET") ?? "";
const HORAS_VALIDEZ = 48;
const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

const chatsAutorizados = () =>
  (Deno.env.get("TELEGRAM_CHAT_IDS") ?? "").split(",").map((c) => c.trim()).filter(Boolean);

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });

async function tg(metodo: string, payload: Record<string, unknown>) {
  const r = await fetch(`${API}/${metodo}`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(payload),
  });
  return { ok: r.ok, data: await r.json().catch(() => ({})) };
}

async function sha256(texto: string): Promise<string> {
  const buf = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(texto));
  return Array.from(new Uint8Array(buf)).map((b) => b.toString(16).padStart(2, "0")).join("");
}

function nonceAleatorio(): string {
  return Array.from(crypto.getRandomValues(new Uint8Array(16))).map((b) => b.toString(16).padStart(2, "0")).join("");
}

function iguales(a: string, b: string): boolean {
  if (!a || a.length !== b.length) return false;
  let d = 0;
  for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return d === 0;
}

const bitacora = (accion: string, detalle: string) =>
  db.from("bitacora").insert({ agente: "telegram", tarea: "notificar_telegram_socios", accion, detalle });

// ───────────────────────── 1) Avisos ─────────────────────────
const ICONOS: Record<string, string> = {
  aprobacion: "✅ Por aprobar",
  pregunta: "❓ Pregunta",
  sugerencia: "💡 Sugerencia",
  problema: "🚨 Problema",
};

function contieneSecretos(texto: string): boolean {
  return /(api[_-]?key|token|password|contraseña|secret|Atzr\|)/i.test(texto);
}

async function enviar(tipo: string, titulo: string, detalle = "", codigo = "") {
  if (!ICONOS[tipo]) return json({ ok: false, error: "tipo debe ser aprobacion, pregunta, sugerencia o problema" }, 400);
  if (!titulo) return json({ ok: false, error: "Falta titulo" }, 400);
  const chats = chatsAutorizados();
  if (!TOKEN || chats.length === 0) return json({ ok: false, error: "Faltan TELEGRAM_BOT_TOKEN o TELEGRAM_CHAT_IDS" }, 500);

  let texto = `${ICONOS[tipo]}${codigo ? ` · ${codigo}` : ""}\n${titulo}`;
  if (detalle) texto += `\n\n${detalle}`;
  if (tipo === "aprobacion" || tipo === "pregunta") texto += "\n\nSe responde por correo desde admin1@any-goods.com.";
  if (contieneSecretos(texto)) return json({ ok: false, error: "El mensaje parece contener una credencial; no se envía" }, 400);
  texto = texto.slice(0, 4000);

  const res = await Promise.all(chats.map((chat_id) => tg("sendMessage", { chat_id, text: texto, disable_web_page_preview: true })));
  const entregados = res.filter((r) => r.ok).length;
  await bitacora(`telegram_${tipo}`, `${codigo} ${titulo}`.trim() + ` → ${entregados}/${chats.length}`);
  return json({ ok: entregados === chats.length, entregados, total: chats.length });
}

// ───────────────────────── 2) Solicitud de autonomía con botones ─────────────────────────
async function estadoSolicitud(codigo: string) {
  const { data: ap } = await db.from("aprobaciones").select("codigo,titulo,tarea,estado,detalle").eq("codigo", codigo).maybeSingle();
  if (!ap || !/^Solicitud de autonom/i.test(ap.titulo)) return { error: "No es una Solicitud de autonomía" };
  if (["rechazada", "expirada"].includes(ap.estado)) return { error: `La solicitud está ${ap.estado}` };
  const { data: conf } = await db.from("confirmaciones_autonomia").select("canal").eq("aprobacion_codigo", codigo);
  const canales = new Set((conf ?? []).map((c) => c.canal));
  return { ap, canales };
}

async function solicitarAutonomia(codigo: string) {
  const s = await estadoSolicitud(codigo);
  if ("error" in s) return json({ ok: false, error: s.error }, 400);
  if (!s.canales.has("email_admin1") || !s.canales.has("email_info")) {
    return json({ ok: false, error: "Primero deben aprobar por correo admin1 e info" }, 400);
  }
  if (s.canales.has("telegram")) return json({ ok: false, error: "Telegram ya fue confirmado" }, 400);

  const nonce = nonceAleatorio();
  await db.from("botones_telegram").update({ usado: true }).eq("aprobacion_codigo", codigo).eq("usado", false);
  const { error } = await db.from("botones_telegram").insert({
    aprobacion_codigo: codigo,
    nonce_hash: await sha256(`${codigo}:${nonce}`),
    expira_en: new Date(Date.now() + HORAS_VALIDEZ * 3_600_000).toISOString(),
  });
  if (error) return json({ ok: false, error: error.message }, 500);

  const texto =
    `🔐 Solicitud de autonomía ${codigo}\n` +
    `Tarea: ${s.ap.tarea}\n` +
    `Ya aprobaron por correo admin1 e info.\n\n` +
    `Si la apruebas, el agente hará esta tarea sin pedir permiso cada vez. ` +
    `Basta con que uno de los dos responda. Vence en ${HORAS_VALIDEZ} horas.\n` +
    `Si no reconoces esta solicitud, pulsa Rechazar.`;
  const botones = {
    inline_keyboard: [[
      { text: "✅ Aprobar", callback_data: `ok:${codigo}:${nonce}` },
      { text: "❌ Rechazar", callback_data: `no:${codigo}:${nonce}` },
    ]],
  };
  const chats = chatsAutorizados();
  const res = await Promise.all(chats.map((chat_id) => tg("sendMessage", { chat_id, text: texto, reply_markup: botones })));
  await bitacora("telegram_solicitud_autonomia", `${codigo} enviada a ${res.filter((r) => r.ok).length}/${chats.length}`);
  return json({ ok: true, enviada: true });
}

async function procesarBoton(cb: any) {
  const chatId = String(cb.message?.chat?.id ?? "");
  const nombre = [cb.from?.first_name, cb.from?.last_name].filter(Boolean).join(" ") || chatId;
  const responder = (text: string) => tg("answerCallbackQuery", { callback_query_id: cb.id, text, show_alert: true });

  if (!chatsAutorizados().includes(chatId) || String(cb.from?.id) !== chatId) {
    await bitacora("telegram_boton_no_autorizado", `chat ${chatId}`);
    return responder("No estás autorizado para aprobar.");
  }
  const [accion, codigo, nonce] = String(cb.data ?? "").split(":");
  if (!["ok", "no"].includes(accion) || !codigo || !nonce) return responder("Botón inválido.");

  const { data: fila } = await db.from("botones_telegram").select("*")
    .eq("aprobacion_codigo", codigo).eq("usado", false)
    .order("creado_en", { ascending: false }).limit(1).maybeSingle();
  if (!fila || !iguales(await sha256(`${codigo}:${nonce}`), fila.nonce_hash)) return responder("Esta solicitud ya fue respondida o reemplazada.");
  if (new Date(fila.expira_en) < new Date()) {
    await db.from("botones_telegram").update({ usado: true }).eq("id", fila.id);
    return responder("La solicitud venció. El agente puede pedirla de nuevo.");
  }
  await db.from("botones_telegram").update({ usado: true }).eq("id", fila.id);

  const s = await estadoSolicitud(codigo);
  if ("error" in s) return responder(s.error);
  const marcar = (txt: string) =>
    tg("editMessageText", { chat_id: chatId, message_id: cb.message.message_id, text: `${cb.message.text}\n\n${txt}` });

  if (accion === "no") {
    await db.from("aprobaciones").update({
      estado: "rechazada", decidida_en: new Date().toISOString(), comentario: `Rechazada por Telegram por ${nombre}`,
    }).eq("codigo", codigo);
    await db.from("permisos_agente").update({ aprobaciones_seguidas: 0 }).eq("tarea", s.ap.tarea);
    await bitacora("telegram_autonomia_rechazada", `${codigo} por ${nombre}`);
    await marcar(`❌ Rechazada por ${nombre}`);
    return responder("Rechazada. La tarea sigue requiriendo aprobación.");
  }

  const { error: e1 } = await db.from("confirmaciones_autonomia").insert({
    aprobacion_codigo: codigo, canal: "telegram", confirmado_por: `telegram: ${nombre} (${chatId})`,
  });
  if (e1) return responder(`Error: ${e1.message}`);
  // admin1 ya aprobó por correo (requisito previo), por eso decidida_por = admin1.
  await db.from("aprobaciones").update({
    estado: "aprobada", decidida_por: "admin1@any-goods.com", decidida_en: new Date().toISOString(),
    comentario: `Tercera confirmación por Telegram: ${nombre}`,
  }).eq("codigo", codigo);
  const { error: e2 } = await db.from("permisos_agente").update({ nivel: "autonomo", aprobado_por: `admin1 + info + ${nombre}` })
    .eq("tarea", s.ap.tarea);
  await bitacora("telegram_autonomia_aprobada", `${codigo} (${s.ap.tarea}) por ${nombre}${e2 ? ` — error: ${e2.message}` : ""}`);
  await marcar(e2 ? `⚠️ Aprobada por ${nombre}, pero hubo un error: ${e2.message}` : `✅ Aprobada por ${nombre}. La tarea ya es autónoma.`);
  return responder(e2 ? "Hubo un error; revisen el resumen." : "Aprobada. La tarea ya es autónoma.");
}

// ───────────────────────── 3) Webhook ─────────────────────────
async function webhook(update: any) {
  if (update.callback_query) {
    await procesarBoton(update.callback_query);
  } else if (update.message?.chat?.type === "private" && /^\/start/.test(update.message.text ?? "")) {
    const c = update.message.chat;
    const nombre = [c.first_name, c.last_name, c.username && `@${c.username}`].filter(Boolean).join(" ");
    await db.from("telegram_chats").upsert({ chat_id: c.id, nombre });
    await tg("sendMessage", {
      chat_id: c.id,
      text: "Hola. Soy el agente de Anygoods. Tu chat quedó registrado; recibirás avisos cuando un socio lo autorice.",
    });
  }
  return json({ ok: true }); // a Telegram siempre se le responde 200
}

async function verChats() {
  const { data } = await db.from("telegram_chats").select("chat_id,nombre,registrado_en").order("registrado_en");
  const autorizados = chatsAutorizados();
  return json({ ok: true, chats: (data ?? []).map((c) => ({ ...c, autorizado: autorizados.includes(String(c.chat_id)) })) });
}

async function configurarWebhook() {
  if (!TOKEN || WEBHOOK_SECRET.length < 24) return json({ ok: false, error: "Faltan TELEGRAM_BOT_TOKEN o TELEGRAM_WEBHOOK_SECRET (mín. 24 caracteres)" }, 500);
  const url = `${Deno.env.get("SUPABASE_URL")}/functions/v1/telegram`;
  const r = await tg("setWebhook", { url, secret_token: WEBHOOK_SECRET, allowed_updates: ["message", "callback_query"] });
  return json({ ok: r.ok, respuesta: r.data?.description });
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ ok: false, error: "Usa POST" }, 405);
  let body: any;
  try { body = await req.json(); } catch { return json({ ok: false, error: "JSON inválido" }, 400); }

  const secretoTelegram = req.headers.get("x-telegram-bot-api-secret-token") ?? "";
  if (secretoTelegram) {
    if (!iguales(secretoTelegram, WEBHOOK_SECRET)) return json({ ok: false }, 401);
    return webhook(body);
  }

  if (!iguales(req.headers.get("apikey") ?? "", Deno.env.get("SUPABASE_ANON_KEY") ?? "")) {
    return json({ ok: false, error: "No autorizado" }, 401);
  }
  switch (body.accion) {
    case "enviar": return enviar(body.tipo, body.titulo, body.detalle, body.codigo);
    case "solicitar_autonomia": return solicitarAutonomia(body.aprobacion);
    case "ver_chats": return verChats();
    case "configurar_webhook": return configurarWebhook();
    default: return json({ ok: false, error: "accion inválida" }, 400);
  }
});
