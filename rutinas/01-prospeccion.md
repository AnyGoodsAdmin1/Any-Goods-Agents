Ejecuta la rutina de prospección de Anygoods LLC. Lee primero CLAUDE.md y respeta la tabla permisos_agente de Supabase.

1. Usa el agente cazador-de-marcas para encontrar 15 marcas nuevas en internet (sin herramientas pagas) en la categoría
   de la semana (si no hay una definida en la tabla tareas, elige una categoría de consumo no restringida y dilo en el resumen).
2. Usa el agente investigador-de-marcas con las 5 de mayor puntaje y con las marcas en estado 'prospecto' más antiguas, hasta 8 en total.
3. Usa el agente analista-de-rentabilidad con las que queden 'calificada'.
4. Para cada marca calificada con un canal de contacto, usa el agente redactor-de-outreach para crear los borradores de la secuencia
   y la solicitud en aprobaciones. No envíes nada.
5. Registra todo en bitacora. Termina con un resumen en español de 5 líneas (el envío a admin1 lo hace la rutina 02).
Si algo falla o pasa algo urgente (rebotes masivos, marca molesta, error), avisa de inmediato con la función telegram (accion enviar) tipo 'problema'.
