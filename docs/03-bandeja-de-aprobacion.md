# Bandeja de aprobación por correo

**El agente envía desde:** admin1@any-goods.com (su buzón de trabajo).
**Aprobador único:** info@any-goods.com. Solo las respuestas que vengan de ese correo cuentan; el agente no tiene acceso a ese buzón.

## Cómo funciona
```
Agentes preparan trabajo ──► Supabase (tabla aprobaciones, estado "pendiente")
                                   │
      secretario-de-aprobaciones envía 1 correo-resumen desde admin1@any-goods.com
                                   ▼
                          info@any-goods.com
                 responde en el mismo hilo: APROBAR / RECHAZAR / CAMBIAR
                                   │
             secretario lee la respuesta (solo de info@any-goods.com) y actualiza Supabase
                                   ▼
          el agente responsable ejecuta solo lo aprobado y lo anota en la bitácora
```

Además del correo, Juan Pablo y Juan Pedro reciben un **aviso por Telegram** cuando hay algo pendiente
(ver `docs/05-notificaciones-telegram.md`). El aviso solo informa: se aprueba respondiendo el correo.

## Cómo responder (copia y pega)
Responde al correo-resumen, en el mismo hilo, con una o varias líneas:

```
APROBAR A-0012 A-0013
RECHAZAR A-0014 la marca es muy pequeña
CAMBIAR A-0015 el asunto debe mencionar su producto estrella
```
- Para las **preguntas de los agentes** (datos de Amazon que solo ustedes consultan): `RESPUESTA I-0003 el dato` o
  `NO DISPONIBLE I-0004`. Ver `docs/02-datos-de-amazon.md`.
- `APROBAR TODO` aprueba todos los códigos **de ese resumen** (no los de otros).
- Un rechazo prima siempre sobre la aprobación (decisión de los socios, 2026-12-30): info@any-goods.com escribe primero lo que aprueba y luego lo que rechaza. "Aprobar Todo. Rechazar A-0044 por bajo margen" = se aprueban todos los códigos de ese resumen menos A-0044, que queda rechazado con ese motivo. Es una respuesta clara, no ambigua.
- Lo que no respondas queda pendiente; a los 7 días expira y **no se ejecuta**.
- El agente responde en el hilo confirmando lo que entendió. Si algo no cuadra, corrígelo respondiendo de nuevo.

## Ejemplo del correo que recibirás
```
Asunto: [Anygoods Agente] Resumen y aprobaciones — 2026-12-03 (3 pendientes)

1) PENDIENTES DE APROBAR
A-0012 · Primer correo + secuencia a "Acme Snacks" (CEO: Jane Doe)
   Por qué: puntaje 78. Su producto principal tiene 11 vendedores y está 20% bajo el precio de su web.
   Correo 1 (asunto: "Your Amazon listings for Acme Bars"): <texto completo>
   Seguimientos: <textos completos, propios de esa marca>
   Fuentes: <dato y enlace>
A-0013 · ...

2) LO QUE HICE SOLO DESDE EL ÚLTIMO RESUMEN
- 15 marcas nuevas encontradas (snacks saludables), 6 investigadas, 3 calificadas.
- 2 seguimientos enviados de secuencias aprobadas. 1 respuesta recibida (ver alertas).

3) ALERTAS
- "Bloom Tea" respondió interesada y pregunta por precios → pasa a un socio (el agente no habla de precios).

4) EMBUDO
prospecto 42 · investigada 12 · calificada 7 · contactada 9 · en conversación 2 · negociando 1

CÓMO RESPONDER: APROBAR A-0012 / RECHAZAR A-0013 motivo / CAMBIAR A-0014 instrucciones / APROBAR TODO
```

## Requisito técnico
El conector de Gmail que usan los agentes debe estar iniciado con **admin1@any-goods.com**: desde ahí se envían los resúmenes
a info@any-goods.com y los correos aprobados a las marcas, y ahí llegan las respuestas.
**Nunca** conecten info@any-goods.com al agente: si el agente tuviera acceso al buzón que aprueba, podría aprobarse a sí mismo.

## Escalera de autonomía
Cuando una tarea que requiere aprobación acumula 20 aprobaciones seguidas sin rechazo, el agente envía una
**"Solicitud de autonomía: <tarea>"**. Para que la tarea pase a ser autónoma se necesitan **2 confirmaciones**:

| # | Quién | Cómo |
|---|---|---|
| 1 | info@any-goods.com | Responde al correo de la solicitud: `APROBAR A-0021` |
| 2 | Juan Pablo **o** Juan Pedro | Llega un mensaje de Telegram con botones **[Aprobar] [Rechazar]**. Basta con que uno pulse Aprobar |

- El mensaje de Telegram solo se envía cuando info@any-goods.com ya aprobó por correo. Vence a las 48 horas.
- Solo cuentan los botones pulsados desde los chats de Juan Pablo y Juan Pedro (autorizados en la configuración).
  Si otra persona pulsa, se ignora y queda registrado.
- Si llega una solicitud que no esperaban, **pulsen Rechazar**.
- Un rechazo en cualquiera de los dos pasos cancela la solicitud.
- Configuración del bot: ver `docs/05-notificaciones-telegram.md`. No requiere ningún servicio pago.
Las tareas prohibidas (aceptar precios, cambios en Amazon, correo/DNS, bancos, credenciales) **nunca** pueden pasar a autónomas
desde el correo: la base de datos lo bloquea y solo un socio puede cambiarlas a propósito.
