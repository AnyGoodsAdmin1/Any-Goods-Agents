Ejecuta la rutina de seguimientos de Anygoods LLC. Lee primero CLAUDE.md.
Los seguimientos van los días 3, 6, 9 y 12 desde el primer correo. Los envía la tarea programada de las 8:07 y 11:07 a. m.;
no los envíes también desde aquí si esa tarea está activa.

1. Busca en Gmail respuestas nuevas de marcas y distribuidores a correos de Anygoods. Para cada una, usa el agente
   redactor-de-outreach para clasificarla, detener la secuencia de esa marca y preparar la respuesta como borrador con su
   solicitud en aprobaciones. Si dicen "no" o piden no recibir más correos: no_contactar = true.
2. Si una marca muestra interés o pregunta por precios/términos, usa el agente negociador-de-cierres para preparar un brief
   para el socio responsable y crea una tarea en la tabla tareas. El agente no responde sobre precios ni términos.
3. Para las marcas con secuencia aprobada, sin respuesta y con proxima_accion_fecha vencida, envía el siguiente seguimiento de `payload.seguimientos` de su propia aprobación, sin cambiarlo
   (tarea enviar_seguimientos_aprobados) y actualiza interacciones y la próxima fecha.
   Si hay una respuesta automática con fecha de regreso, no envíes antes: pon proxima_accion_fecha = día de regreso
   y anótalo en marcas.notas (regla "Marca fuera de la oficina" de CLAUDE.md).
4. Detecta rebotes y marca email_verificado = false en el contacto.
5. Registra todo en bitacora; las alertas importantes saldrán en el próximo resumen.
Si algo falla o pasa algo urgente (rebotes masivos, marca molesta, error), avisa de inmediato con la función telegram (accion enviar) tipo 'problema'.
