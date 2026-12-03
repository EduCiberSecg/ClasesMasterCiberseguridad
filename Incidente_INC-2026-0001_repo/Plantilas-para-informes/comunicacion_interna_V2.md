**MODELO DE COMUNICACIÓN INTERNA · INC-2026-0001**

**1. Matriz de comunicación: a quién, cuándo y por qué canal**

| Destinatario | Cuándo | Qué se le comunica | Canal |
|---|---|---|---|
| Comité de incidentes (seguridad, TI, DPO, Dirección) | Menos de 1 hora desde la detección | Alerta inicial y activación del comité | Teléfono o mensajería **alternativa** al correo corporativo |
| Dirección / Gerencia | Menos de 1 hora, y después cada 2 horas | Gravedad, impacto, decisiones que necesita | Reunión breve o llamada |
| DPO / responsable de privacidad | Menos de 1 hora | Posible brecha de datos personales; arranca el reloj de 72 h | Llamada y correo |
| Informática | Inmediato | Órdenes de contención y tareas | Canal de incidentes |
| Empleados afectados (destinatarios del correo) | Menos de 2 horas | Qué hacer y qué **no** hacer | Aviso directo (teléfono o en persona) |
| Toda la plantilla | Cuando se contenga la amenaza | Aviso de phishing activo y recordatorio de normas | Correo corporativo (ya seguro) y tablón |
| Clientes afectados | Solo si hay riesgo alto, tras decisión del DPO | Comunicación conforme al art. 34 del RGPD | Carta o correo individual |
| Prensa y terceros | Solo la persona portavoz designada | Mensaje único y validado | Comunicado |

> **Regla.** Si el correo corporativo puede estar comprometido, las comunicaciones sobre el incidente se hacen por un canal alternativo. Los mensajes llevan una clasificación de confidencialidad (por ejemplo, TLP:AMBER) y no incluyen datos personales innecesarios.

**2. Modelo A · Alerta inicial a Dirección y DPO**

> **Asunto:** [CONFIDENCIAL] Incidente de seguridad INC-2026-0001 · gravedad ALTA
>
> **Qué ha pasado:** varios empleados han recibido un correo que suplanta a RR. HH.; uno ha ejecutado un archivo adjunto. Informática ha detectado conexiones salientes sospechosas e intentos de acceso a carpetas compartidas.
> **Qué sabemos:** 1 equipo comprometido confirmado; se sospecha de otros. Existe riesgo de que se hayan extraído datos personales de clientes.
> **Qué hemos hecho:** [aislamiento, bloqueo, preservación de evidencias].
> **Qué necesitamos de ustedes:** convocar el comité hoy a las [hh:mm]; el DPO debe valorar la notificación a la AEPD (plazo máximo de 72 h desde [hh:mm del dd/mm]).
> **Próxima actualización:** a las [hh:mm].
> **Contacto:** [nombre] · Ext. 100.

**3. Modelo B · Aviso a toda la plantilla**

> **Asunto:** Aviso de seguridad: correo falso de «Recursos Humanos»
>
> Estamos gestionando un correo fraudulento que se hace pasar por RR. HH. y trae un archivo adjunto. **Si lo has recibido:**
> 1. **No abras** el adjunto ni hagas clic en ningún enlace.
> 2. **Si ya lo abriste o ejecutaste:** desconecta el equipo de la red (cable o Wi-Fi), **no lo apagues** y llama a la Ext. 100.
> 3. No reenvíes el correo: avisa a `seguridad@empresa.example`.
>
> Recuerda: nunca se sanciona un aviso de buena fe. Gracias por ayudarnos a proteger los datos de nuestros clientes.

**4. Modelo C · Actualización periódica (cada 2 horas)**

| Campo | Contenido |
|---|---|
| Hora de la actualización | [hh:mm] |
| Estado | [Contención / Erradicación / Recuperación] |
| Novedades desde la última actualización | [qué se ha encontrado o resuelto] |
| Impacto en el negocio | [servicios afectados y estimación de restablecimiento] |
| Decisiones pendientes | [qué se pide a Dirección] |
| Notificaciones realizadas o previstas | [AEPD, INCIBE-CERT, afectados] |
| Próxima actualización | [hh:mm] |

**5. Modelo D · Cierre**

> **Asunto:** Cierre del incidente INC-2026-0001
>
> El incidente se da por contenido y resuelto el [dd/mm/2026]. Resumen: [causa, impacto y medidas]. Se mantiene una monitorización reforzada durante 30 días y el informe de lecciones aprendidas se presentará el [dd/mm/2026].
