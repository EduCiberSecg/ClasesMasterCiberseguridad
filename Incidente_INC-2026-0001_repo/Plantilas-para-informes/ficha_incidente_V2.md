**FICHA DE REGISTRO DEL INCIDENTE · INC-2026-0001**

| Campo | Contenido |
|---|---|
| **ID del incidente** | INC-2026-0001 |
| **Estado** | En respuesta (contención en curso) |
| **Fecha y hora de detección (T+0)** | [dd/mm/2026 hh:mm] (zona horaria: [Europe/Madrid]) |
| **Detectado por** | Departamento de informática: alertas del antivirus, conexiones salientes sospechosas e intentos de acceso a carpetas compartidas |
| **Responsable del incidente** | [Nombre y apellidos], responsable del equipo de ciberseguridad |
| **Contacto** | Ext. 100 · `seguridad@empresa.example` |
| **Tipo** | Código dañino + acceso no autorizado + posible fuga de información |
| **Gravedad / prioridad** | **ALTA** · respuesta inmediata (escala a CRÍTICA si se confirma una exfiltración masiva) |
| **Descripción** | Varios empleados recibieron un correo que suplantaba a RR. HH.; uno abrió el adjunto y ejecutó `Proyecto_ssh.bat`, que instala OpenSSH Server, abre el puerto 22 y autoriza una clave pública externa. Se observan conexiones salientes y accesos a carpetas compartidas |
| **Vector inicial** | Phishing con adjunto (T1566.001) y ejecución por el usuario (T1204.002) |
| **Sistemas afectados** | `PC-USR-014` (confirmado); servidor de ficheros, Active Directory, CRM y perímetro (en sospecha) |
| **Usuarios afectados** | 1 confirmado; [n] destinatarios del correo |
| **Datos implicados** | Posibles datos personales de clientes (categorías: identificación y contacto; [por confirmar]) |
| **Origen del ataque** | IP ficticia `10.10.10.10`; dominio `rrhh-portal-empresa.example` |

**Indicadores de compromiso (IOC)**

| Tipo | Valor |
|---|---|
| SHA-256 de `Proyecto_ssh.bat` | `4b6ae224b1bccdc7931fa2ac5107c1f0bc82b8f62a87262346fc102a3bd38a37` |
| IP | `203.0.113.45` |
| Dominio | `rrhh-portal-empresa.example` |
| Servicio | `sshd` (eventos 7045 y 4697) |
| Reglas de firewall | `OpenSSH-LocalSubnet`, `OpenSSH-Lab-Public`, `Allow-Ping-ICMPv4` |
| Capacidad de Windows | `OpenSSH.Server~~~~0.0.1.0` |
| Ficheros de claves | `C:\ProgramData\ssh\administrators_authorized_keys` y `.ssh\authorized_keys` del usuario |
| Fichero de informe | `C:\ProgramData\OpenSSH-Install-Report.txt` |
| Clave pública | `ssh-ed25519 …` con comentario `kali-windows` (huella SHA-256: [rellenar con `ssh-keygen -lf`]) |
| Cuenta | `ciberseguridad` |
| Puerto | 22/TCP en un puesto de trabajo |

**Cronología y plazos objetivo**

| Momento | Acción | Responsable | Estado |
|---|---|---|---|
| T+0 | Detección y apertura de la ficha; clasificación ALTA; activación del comité de incidentes | Informática / Responsable de seguridad | [hecho / pendiente] |
| T+0:30 | Captura de RAM y salidas de red **sin apagar**; cálculo de SHA-256; inicio de la cadena de custodia | Analista forense | [hecho / pendiente] |
| T+0:45 | Aislamiento del equipo de la red | Administrador | [hecho / pendiente] |
| T+1:00 | Bloqueo de la IP y del dominio; purga del correo; restablecimiento de credenciales del usuario | Administrador | [hecho / pendiente] |
| T+2:00 | Análisis del correo y del archivo; extracción de IOC y barrido en la red | Analista forense | [hecho / pendiente] |
| Antes de las 72 h | Notificación a la AEPD (por fases si faltan datos) si hay riesgo para los afectados | DPO | [hecho / pendiente] |
| T+24 h | Erradicación y verificación; recuperación por fases | Administrador | [hecho / pendiente] |
| +10 días | Informe de lecciones aprendidas | Responsable de seguridad |
**Evidencias recogidas** (detalle y hashes en el registro de cadena de custodia): memoria RAM, salidas de red y procesos, registros `.evtx`, correo `.eml` con cabeceras, `Proyecto_ssh.bat`, imagen de disco, registros perimetrales y capturas de tráfico.

**Notificaciones**

| Destinatario | ¿Procede? | Fecha y hora | Observaciones |
|---|---|---|---|
| Dirección y DPO | Sí | | Menos de 1 hora desde la detección |
| AEPD (art. 33 RGPD) | [Sí / No, con motivo] |  | Plazo máximo: 72 h desde que se tuvo constancia |
| Afectados (art. 34 RGPD) | [Solo si hay riesgo alto] |  | Lenguaje claro y medidas recomendadas |
| INCIBE-CERT | Recomendado |  | Apoyo técnico; aportar cabeceras, hashes e IOC |
| Fuerzas y Cuerpos de Seguridad | [Valorar denuncia] |  | Conservar la cadena de custodia |

**Impacto estimado:** [económico, operativo, reputacional y legal; completar al cierre].
**Medidas adoptadas:** aislamiento, bloqueo de IOC, revocación de claves y contraseñas, eliminación de `sshd`, reglas y capacidad de Windows, recuperación por fases y monitorización reforzada 30 días.
**Lecciones aprendidas y mejoras:** [completar en el informe de cierre].
**Cierre del incidente:** [fecha] · Aprobado por: [nombre y cargo].
