# Rutinas automáticas

Cada rutina es un texto (prompt) que una **tarea programada de Claude** ejecuta sola, sin que nadie abra una sesión.
Las tareas activas y sus horarios están al final de esta página.
Mientras tanto, cualquiera puede correr una rutina a mano escribiendo en Claude Code: "ejecuta la rutina 01".

| # | Rutina | Frecuencia | Agentes |
|---|---|---|---|
| 01 | `01-prospeccion.md` — buscar, investigar y calificar marcas; preparar correos | Dos turnos al día (días hábiles) | cazador, investigador, analista, redactor |
| 02 | `02-aprobaciones-y-resumen.md` — procesar respuestas de info@any-goods.com, ejecutar lo aprobado, enviar resumen | 1–2 veces al día | secretario, redactor |
| 03 | `03-seguimientos.md` — revisar respuestas de marcas y enviar seguimientos de secuencias aprobadas | Diaria | redactor, negociador |
| 04 | `04-operaciones-amazon.md` — análisis con datos que entregan los socios (inventario, salud, Buy Box, PPC) | Semanal | gerente, estratega-ppc, optimizador |
| 05 | `05-respuestas-andres.md` — calcular si conviene y preparar la respuesta a cada marca que contestó | Diaria (días hábiles) | negociador |
| 06 | `06-distribuidores-tomas.md` — hasta 5 distribuidores autorizados para que un socio abra cuenta | Semanal | buscador-de-distribuidores |

Requisitos para activarlas: proyecto de Supabase creado con las migraciones, y conectores de Gmail y Supabase
habilitados para las tareas programadas.

## Tareas programadas activas (lunes a viernes, hora de Colombia, excepto festivos de EE. UU.)
- **"Anygoods: buscar marcas nuevas cada día"** (id `trig_01TepusZNv1ZJyoH6eEydpiF`): 7:00 a 9:30 a. m. Busca, investiga y califica
  marcas; deja escritos los correos y sus solicitudes de aprobación. No envía correos.
  Segundo turno, de 12:55 a 3:30 p. m. (pedido de los socios, 2026-12-29): activado por un socio en la pantalla de tareas programadas;
  primera corrida esperada: 2026-12-30.
- **"Anygoods: enviar el resumen diario de marcas"** (id `trig_01No6GHmiqNXE3Dbc1sfshE7`): 10:00 a. m. Envía el único resumen diario a info@any-goods.com.
- **"Anygoods: marcas por responder"**: todos los días, 1:45 p. m. Correo a info@any-goods.com con las marcas que esperan respuesta de un socio.
- **"Anygoods: Andrés responde a las marcas"** (`05-respuestas-andres.md`): 9:12 a. m. Deja respuestas para aprobación. No envía. Pendiente de activar.
- **"Anygoods: Tomás busca distribuidores"** (`06-distribuidores-tomas.md`): lunes, 2:32 p. m. Pendiente de activar.
- **"Anygoods: procesar aprobaciones y enviar correos a marcas"** (id `trig_011RwkgDWJRzJXnRt5rqRw7F`): días hábiles a las
  8:07 y 11:07 a. m. hora Colombia. Lee las respuestas de info@any-goods.com al correo-resumen, registra las decisiones y
  envía lo aprobado solo en días hábiles (sin festivos de EE. UU.), de 8:00 a 12:00 hora Colombia.
- **Requiere** que la tarea tenga los conectores **Gmail (admin1@any-goods.com)** y **Supabase**, agregados desde la
  pantalla de tareas programadas de claude.ai. Sin ellos se detiene sin enviar nada.
- Esa misma tarea envía los **seguimientos de los días 3, 6, 9 y 12** a las marcas que no contestan, con los textos propios que info@any-goods.com aprobó para cada marca.
