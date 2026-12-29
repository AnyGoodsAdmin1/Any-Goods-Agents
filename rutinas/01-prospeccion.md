Ejecuta la rutina de prospección de Anygoods LLC. Lee primero CLAUDE.md y respeta la tabla permisos_agente de Supabase.

**Dos turnos por día hábil (pedido de los socios, 2026-12-29), hora de Colombia:** mañana, de 6:55 a 9:30 a. m.; tarde, de 12:55 a 3:30 p. m.
Límites **por turno** (2026-12-29): 30 marcas nuevas, 15 investigadas y correos para las 4 mejores calificadas. Los dos turnos usan la misma categoría de la semana.
En el turno de la tarde: revisa en bitacora y en marcas lo que hizo el de la mañana, busca en fuentes distintas y no repitas marcas.
Sus correos por aprobar salen en el resumen del siguiente día hábil.

1. Usa el agente cazador-de-marcas para encontrar hasta 30 marcas nuevas en internet (sin herramientas pagas) en la categoría
   de la semana. Si hay una tarea abierta "Categoría de la semana: X", usa X; si no, rota las de prioridad 1 de
   docs/06-categorias.md (Juguetes y bebé → Deportes y aire libre → Mascotas → Automotriz → Hogar y cocina →
   Herramientas manuales → Salud y belleza), contando las semanas desde el lunes 4 de enero de 2027 (Juguetes y bebé). Nunca uses categorías excluidas.
2. Usa el agente investigador-de-marcas con las 10 de mayor puntaje y con las marcas en estado 'prospecto' más antiguas, hasta 15 en total.
3. Usa el agente analista-de-rentabilidad con las que queden 'calificada'.
4. Para las 4 mejores marcas calificadas con un canal de contacto y sin correo todavía (cuentan también las de turnos anteriores), usa el agente redactor-de-outreach para escribir un primer correo
   distinto y sus cuatro seguimientos, con fuentes, y la solicitud en aprobaciones. No envíes nada.
   Las demás quedan 'calificada' para los turnos siguientes. El tope es 4 porque cada marca son hasta 5 correos y la tarea de envíos manda máximo 20 por corrida.
5. Registra todo en bitacora. Termina con un resumen en español de 5 líneas (el resumen a info@any-goods.com lo envía la rutina 02).
Si algo falla o pasa algo urgente (rebotes masivos, marca molesta, error), avisa de inmediato con la función telegram (accion enviar) tipo 'problema'.
