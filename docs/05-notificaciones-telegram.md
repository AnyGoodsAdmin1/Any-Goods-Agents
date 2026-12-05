# Avisos por Telegram

Los agentes avisan por Telegram a **Juan Pablo Velásquez** y **Juan Pedro Henriquez** cuando hay:

| Tipo | Ejemplo |
|---|---|
| ✅ Por aprobar | "3 correos a marcas esperan aprobación (A-0012, A-0013, A-0014)" |
| ❓ Pregunta | "I-0005: ¿cuánto inventario FBA hay de B0XXXX? Está en Inventory → FBA Inventory" |
| 💡 Sugerencia | "La categoría mascotas responde el doble que snacks; propongo enfocarnos ahí" |
| 🚨 Problema | "3 correos rebotaron", "una marca respondió molesta", "llegó una solicitud de autonomía" |

**Qué se puede aprobar por Telegram:** solo las **solicitudes de autonomía**, con los botones [Aprobar] [Rechazar]
(segundo paso, después de que info@any-goods.com apruebe por correo; ver `docs/03-bandeja-de-aprobacion.md`).
Todo lo demás (correos a marcas, respuestas a preguntas) se aprueba por correo desde info@any-goods.com.
Si alguien *escribe* "apruebo" en Telegram, no cuenta. Por Telegram nunca se envían claves ni datos sensibles.

## Configuración (una sola vez, unos 10 minutos)

### 1. Crear el bot (lo hace un socio)
1. En Telegram, busca **@BotFather** (tiene la marca azul de verificado) y ábrelo.
2. Escribe `/newbot`.
3. Nombre: `Anygoods Agente`. Usuario: algo que termine en `bot`, por ejemplo `anygoods_agente_bot`.
4. BotFather te da un **token** (algo como `123456:ABC-...`). **Es una clave:** no la pegues en chats, correos ni GitHub.
   Pégala tú mismo en Supabase → Edge Functions → Secrets como `TELEGRAM_BOT_TOKEN`.
5. En el mismo lugar crea `TELEGRAM_WEBHOOK_SECRET` con un texto aleatorio largo (30+ caracteres, por ejemplo generado
   por un gestor de contraseñas). Sirve para que solo Telegram pueda hablar con la función.

### 2. Cada socio activa el bot
Cuando les avise que el bot está conectado (paso 3), Juan Pablo y Juan Pedro, cada uno desde el Telegram de su celular:
1. Abren `t.me/<usuario_del_bot>` (o lo buscan por su nombre).
2. Pulsan **Iniciar / Start** y escriben "hola".

Hace falta por una regla de Telegram: un bot **no puede escribirle a nadie solo con su número de teléfono**.
La persona tiene que iniciar el chat primero, una única vez.

### 3. Registrar los chats
Primero despliego la función y la registro en Telegram (`configurar_webhook`). Después ambos pulsan Iniciar y yo llamo
a la función con `ver_chats`. Así salen los nombres y los
"chat ID" de quienes iniciaron el bot. Ustedes confirman que son los suyos y los guardan como secret
`TELEGRAM_CHAT_IDS` (separados por coma). Si aparece alguien desconocido, no lo agreguen.

### 4. Prueba
Envío un mensaje de prueba de cada tipo para confirmar que les llega a los dos.

## Reglas para los agentes
- Agrupar: **un mensaje por rutina** que resuma lo pendiente (no un mensaje por cada cosa). Los problemas urgentes sí se avisan de inmediato.
- Mensajes cortos: qué pasó, el código (A-/I-) y qué tienen que hacer. El detalle completo va en el correo.
- Nada de datos sensibles: ni códigos, ni claves, ni datos bancarios, ni información personal de terceros.
- Si un socio quiere dejar de recibir avisos, basta con quitar su chat ID del secret.
