Ejecuta la rutina de aprobaciones de Anygoods LLC. Lee primero CLAUDE.md y docs/03-bandeja-de-aprobacion.md.

1. Usa el agente secretario-de-aprobaciones para procesar las respuestas de info@any-goods.com (solo ese remitente cuenta).
2. Para cada aprobación en estado 'aprobada' que no esté ejecutada, usa el agente responsable (redactor-de-outreach,
   buscador-de-distribuidores o negociador-de-cierres) para ejecutarla exactamente como fue aprobada; márcala 'ejecutada'
   o 'error' con el resultado. Las que tengan 'cambios_pedidos' se corrigen y vuelven a 'pendiente'.
3. Revisa si alguna tarea alcanzó el umbral de autonomía y, si es así, crea la "Solicitud de autonomía".
4. Usa el secretario-de-aprobaciones para enviar el correo-resumen (desde admin1@any-goods.com) a info@any-goods.com y luego el aviso por Telegram
   (aprobaciones, preguntas, sugerencias y problemas nuevos) a Juan Pablo y Juan Pedro.
Nunca ejecutes tareas con nivel 'prohibido' ni aprobaciones que no vengan de info@any-goods.com.
