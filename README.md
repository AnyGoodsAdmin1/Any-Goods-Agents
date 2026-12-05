# Anygoods — Agentes de Brand Direct

Equipo de agentes de IA que trabaja el negocio de **Brand Direct en Amazon FBA** de Anygoods LLC:
buscar marcas, investigarlas, contactarlas, preparar la negociación y apoyar la operación en Amazon.
El agente opera solo en lo seguro y **pide aprobación por correo a info@any-goods.com** (envía desde admin1@any-goods.com) para todo lo demás.

## Qué hay aquí
| Carpeta / archivo | Contenido |
|---|---|
| `CLAUDE.md` | Contexto de la empresa y reglas que todos los agentes deben cumplir |
| `.claude/agents/` | Los 10 agentes expertos |
| `rutinas/` | Lo que corre automáticamente (horarios por definir) |
| `supabase/migrations/` | Base de datos: CRM, permisos del agente, bandeja de aprobación y bitácora |
| `supabase/functions/telegram/` | Avisos por Telegram y botón de aprobación para dar autonomía |
| `docs/01-estructura.md` | Cómo encaja todo y las fases |
| `docs/02-datos-de-amazon.md` | Cómo piden los agentes información de Amazon (sin acceso a la cuenta) |
| `docs/03-bandeja-de-aprobacion.md` | Cómo aprobar o rechazar desde el correo |
| `docs/04-playbook-brand-direct.md` | Embudo, guion de llamada, objeciones y documentos |
| `docs/05-notificaciones-telegram.md` | Cómo configurar los avisos por Telegram |
| `plantillas/` | Plantillas de correo en inglés |

## Cómo usar un agente hoy (sin programar)
Abre este repositorio en Claude Code (web, escritorio o terminal) y escribe en español, por ejemplo:
- "Usa el cazador-de-marcas para encontrar 15 marcas de snacks saludables."
- "Investiga la marca Acme Snacks."
- "Ejecuta la rutina 01."
