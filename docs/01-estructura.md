# Estructura del sistema de agentes de Anygoods

```
                ┌──────────── Tareas programadas de Claude (horarios por definir) ────────────┐
                │  01 Prospección   02 Aprobaciones+Resumen   03 Seguimientos   04 Amazon     │
                └───────────────┬───────────────────────────────────────────────┬─────────────┘
                                ▼                                               ▼
   Agentes (.claude/agents)                                         Datos de Amazon: SOLO los que
   cazador · investigador · analista · redactor · negociador        un socio consulta y entrega
   secretario · optimizador · estratega-ppc · gerente · distrib.    (sin acceso a Seller Central)
                │                         │
                ▼                         ▼
   Supabase (memoria)              Gmail (correo del agente)
   marcas, contactos,              borradores, envíos aprobados,
   interacciones, acuerdos,        resumen diario ──► info@any-goods.com ──► APROBAR / RECHAZAR
   aviso ──► Telegram (Juan Pablo, Juan Pedro): solo informa
   permisos_agente, aprobaciones,
   bitácora
                │
   GitHub: este repositorio guarda las instrucciones de cada agente, la base de datos y las rutinas.
   Cloudflare: fase posterior (automatizaciones más pesadas o conexiones propias).
```

## Tres niveles de permiso
| Nivel | Ejemplos | Cómo funciona |
|---|---|---|
| **Autónomo** | Buscar e investigar marcas, encontrar contactos, calcular rentabilidad, actualizar CRM, redactar borradores, enviar seguimientos de secuencias aprobadas, analizar datos de Amazon que entregan los socios, pedirles información | Lo hace y lo cuenta en el resumen |
| **Requiere aprobación** | Primer correo a una marca, responder a marcas, escribir a distribuidores, enviar propuestas, proponer llamadas, proponer tareas nuevas | Lo prepara y espera "APROBAR" de info@any-goods.com. Para volverse autónoma, una tarea necesita: correo de info@any-goods.com + botón Aprobar en Telegram (Juan Pablo o Juan Pedro) |
| **Prohibido** | Aceptar precios o términos, firmar, órdenes de compra, usar Seller Central (ni para consultar), cualquier cambio en Amazon, configuración de correo/DNS, bancos y pagos, credenciales, cambiar sus propios permisos | Nunca. Lo bloquea la base de datos y las instrucciones |

Las reglas viven en dos lugares para mayor seguridad: las instrucciones (`CLAUDE.md`) y la base de datos
(tabla `permisos_agente` con candados que impiden saltárselas).

## Fases
1. **Ahora — Base**: crear proyecto Supabase y aplicar migraciones · conectar Gmail con admin1@any-goods.com (buzón del agente) ·
   primeras corridas manuales de la rutina 01 para calibrar la calidad.
2. **Prospección con aprobación**: activar rutinas 01–03 cuando se definan horarios. Medir respuesta de marcas.
3. **Autonomía ganada**: las tareas con buen historial piden pasar a autónomas.
4. **Operaciones Amazon**: rutina 04 con los datos que entregan los socios. Herramientas pagas (Keepa, SmartScout, Apollo) solo si los datos lo justifican.
