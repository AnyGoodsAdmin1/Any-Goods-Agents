# Bandeja de aprobación por correo

**Aprobador único:** admin1@any-goods.com. Solo las respuestas que vengan de ese correo cuentan.

## Cómo funciona
```
Agentes preparan trabajo ──► Supabase (tabla aprobaciones, estado "pendiente")
                                   │
             secretario-de-aprobaciones envía 1 correo-resumen
                                   ▼
                         admin1@any-goods.com
                 responde en el mismo hilo: APROBAR / RECHAZAR / CAMBIAR
                                   │
             secretario lee la respuesta (solo de admin1) y actualiza Supabase
                                   ▼
          el agente responsable ejecuta solo lo aprobado y lo anota en la bitácora
```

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
- Lo que no respondas queda pendiente; a los 7 días expira y **no se ejecuta**.
- El agente responde en el hilo confirmando lo que entendió. Si algo no cuadra, corrígelo respondiendo de nuevo.

## Ejemplo del correo que recibirás
```
Asunto: [Anygoods Agente] Resumen y aprobaciones — 2026-12-03 (3 pendientes)

1) PENDIENTES DE APROBAR
A-0012 · Primer correo + secuencia a "Acme Snacks" (CEO: Jane Doe)
   Por qué: puntaje 78. Su producto principal tiene 11 vendedores y está 20% bajo el precio de su web.
   Correo 1 (asunto: "Your Amazon listings for Acme Bars"): <texto completo>
   Seguimientos: <textos completos>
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
El conector de Gmail que usan los agentes debe estar conectado a una cuenta desde la que se puedan **enviar** correos a
admin1@any-goods.com y **leer** sus respuestas. Lo más simple es conectar directamente la cuenta admin1@any-goods.com,
o una cuenta de agente (por ejemplo `agente@any-goods.com`) que envíe los resúmenes y los correos aprobados a las marcas.
Recomendación: crear `agente@any-goods.com` en Google Workspace, así queda separado del correo personal de cada socio.

## Escalera de autonomía
Cuando una tarea que requiere aprobación acumula 20 aprobaciones seguidas sin rechazo, el agente envía una
**"Solicitud de autonomía: <tarea>"**. Para que la tarea pase a ser autónoma se necesitan **3 confirmaciones**:

| # | Quién | Cómo |
|---|---|---|
| 1 | admin1@any-goods.com | Responde al correo de la solicitud: `APROBAR A-0021` |
| 2 | info@any-goods.com | Responde desde su propia cuenta: `APROBAR A-0021` |
| 3 | Celular del aprobador | Llega un SMS con un código de 6 dígitos (vale 15 minutos). admin1 o info responden el correo con `CODIGO A-0021 482913` |

- El código lo genera y lo envía una función aparte (`supabase/functions/sms-autonomia`). El agente nunca lo ve antes que ustedes.
  En la base de datos solo se guarda una versión cifrada (hash) y el código vence a los 15 minutos o tras 3 intentos fallidos.
- El número de celular no está en GitHub ni en la base de datos: se guarda como secret de la función.
- Si llega un SMS que no esperaban, **no respondan el código**. Significa que alguien pidió autonomía sin que ustedes lo supieran.
- Un `RECHAZAR` de admin1 o de info cancela la solicitud.

**Requisito:** una cuenta de **Twilio** (servicio para enviar SMS, se paga por mensaje y cuesta unos centavos de dólar cada uno). Pasos:
crear la cuenta en twilio.com → comprar un número con SMS → en Supabase, Edge Functions → Secrets, pegar `TWILIO_ACCOUNT_SID`,
`TWILIO_AUTH_TOKEN`, `TWILIO_FROM` (el número de Twilio) y `TELEFONO_APROBADOR` (el celular en formato internacional,
p. ej. `+57...` si es de Colombia). Esto lo hacen ustedes; el agente no maneja credenciales.
Las tareas prohibidas (aceptar precios, cambios en Amazon, correo/DNS, bancos, credenciales) **nunca** pueden pasar a autónomas
desde el correo: la base de datos lo bloquea y solo un socio puede cambiarlas a propósito.
