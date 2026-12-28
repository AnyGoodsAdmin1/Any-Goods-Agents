Ejecuta la rutina de prospección de Anygoods LLC. Lee primero CLAUDE.md y respeta la tabla permisos_agente de Supabase.

1. Usa el agente cazador-de-marcas para encontrar 15 marcas nuevas en internet (sin herramientas pagas) en la categoría
   de la semana. Si hay una tarea abierta "Categoría de la semana: X", usa X; si no, rota las de prioridad 1 de
   docs/06-categorias.md (Juguetes y bebé → Deportes y aire libre → Mascotas → Automotriz → Hogar y cocina →
   Herramientas manuales → Salud y belleza), contando las semanas desde el lunes 4 de enero de 2027 (Juguetes y bebé). Nunca uses categorías excluidas.
2. Usa el agente investigador-de-marcas con las 5 de mayor puntaje y con las marcas en estado 'prospecto' más antiguas, hasta 8 en total.
3. Usa el agente analista-de-rentabilidad con las que queden 'calificada'.
4. Para cada marca calificada con un canal de contacto, usa el agente redactor-de-outreach para escribir un primer correo
   distinto y sus cuatro seguimientos, con fuentes, y la solicitud en aprobaciones. No envíes nada.
5. Registra todo en bitacora. Termina con un resumen en español de 5 líneas (el resumen a info@any-goods.com lo envía la rutina 02).
Si algo falla o pasa algo urgente (rebotes masivos, marca molesta, error), avisa de inmediato con la función telegram (accion enviar) tipo 'problema'.
