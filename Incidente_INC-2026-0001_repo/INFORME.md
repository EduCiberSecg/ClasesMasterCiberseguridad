# Gestión de un incidente de ciberseguridad · INC-2026-0001

**Informe técnico · Rol: Responsable del equipo de ciberseguridad (Blue Team)**

| | |
|---|---|
| Nombre | [Eduardo Quintero] |
| curso | [Ciberseguridad] |
| Fecha de entrega | 3 de diciembre de 2026 |
| Entorno | Laboratorio aislado: VM Windows 11 («CISO») + VM Kali Linux (edu-5022) |
| Gravedad | ALTA |

> [!IMPORTANT]
> Pruebas realizadas exclusivamente en máquinas virtuales propias, aisladas de producción y autorizadas. Las direcciones  (RFC 5737) y el dominio `rrhh-portal-empresa.example` son ficticios. El script analizado instala una puerta trasera: **no ejecutar fuera de una VM aislada.**

## Índice

- [Resumen ejecutivo y planteamiento](#resumen-ejecutivo-y-planteamiento)
- [1. Prevención y concienciación](#1-prevención-y-concienciación)
- [2. Detección y auditoría](#2-detección-y-auditoría)
- [3. Investigación y análisis](#3-investigación-y-análisis)
- [4. Respuesta y recuperación](#4-respuesta-y-recuperación)
- [5. Notificación y organismos de respuesta](#5-notificación-y-organismos-de-respuesta)
- [6. Simulación de la reunión del equipo de respuesta](#6-simulación-de-la-reunión-del-equipo-de-respuesta)



---

## Resumen ejecutivo y planteamiento

El caso describe una empresa de unos 100 empleados que recibe un correo suplantando a Recursos Humanos. Un trabajador abre el adjunto y ejecuta el archivo. Después, informática detecta conexiones sospechosas, alertas del antivirus e intentos de acceso a carpetas compartidas con datos de clientes. La empresa no tiene procedimiento formal de prevención ni de respuesta.

Para hacerlo **reproducible y con evidencias reales**, este trabajo materializa el incidente en un laboratorio: el archivo que ejecuta la víctima es un script por lotes (`definitivo sin discord.bat`, citado en los diagramas como `Proyecto_ssh.bat`) y el atacante es la máquina Kali. A continuación, el Blue Team (yo) **detecta y contrarresta, paso a paso, todo lo que el script hizo**.

### ¿Qué pasó? La versión corta

- **Ataque (Red Team).** Alguien abrió y ejecutó el .bat como administrador. El script instala OpenSSH Server, deja `sshd` en inicio automático, **inyecta una clave pública ed25519 (*kali-windows*)** en los ficheros `authorized_keys`, abre el puerto 22/TCP y el ping en el firewall, verifica que el puerto escucha y escribe un informe con las IP del equipo. Desde Kali, el atacante entra sin contraseña y obtiene una shell (`ciberseguridad@CISO`) desde la que reconoce el perfil del usuario.

- **Detección (Blue Team).** `netstat -ano` muestra el puerto 22 en escucha (PID 10236) y una sesión ESTABLISHED con 10.10.10.100, la IP del atacante.

- **Contramedidas.** Se detiene y deshabilita `sshd`, se eliminan las tres reglas de firewall que abrió el script, se crea una regla de bloqueo del 22/TCP, se desinstala la capability OpenSSH.Server, se audita y se elimina la clave del atacante en los dos ficheros `authorized_keys` y se restablece la contraseña de la cuenta afectada.

### Mapa «qué hizo el script → qué hicimos nosotros»

| # | Acción del atacante / del BAT | Contramedida del Blue Team | Evidencia |
|---|---|---|---|
| 1 | Ejecución elevada (UAC) del script | Revisión de la cuenta afectada y cambio de contraseña | Cap. 1, 20, 21 |
| 2 | Instala OpenSSH Server (Add-WindowsCapability) | Remove-WindowsCapability OpenSSH.Server | Cap. 14 |
| 3 | sshd en inicio automático + arranque | Stop-Service -Force + Set-Service Disabled; estado Stopped | Cap. 8, 11, 13-15 |
| 4 | Inyecta la clave pública «kali-windows» (persistencia) | Auditoría de claves en todos los perfiles y eliminación en ambos ficheros | Cap. 3, 16-19, 22 |
| 5 | Reglas de firewall: 22/TCP y ICMP (+ regla por defecto de OpenSSH) | Remove-NetFirewallRule ×3 y regla BLOCK-OPENSSH-22 | Cap. 9, 10, 12, 14, 15 |
| 6 | Comprueba el 22/TCP y genera informe con las IP | netstat para detectar escucha y sesión; el informe se preserva como evidencia | Cap. 2, 7 |
| 7 | Acceso desde Kali y reconocimiento (`tree`) | Identificación de la sesión, corte del servicio y bloqueo | Cap. 4-7 |

**Estructura del documento.** Los apartados 1 a 6 siguen el enunciado: prevención y concienciación, detección y auditoría, investigación y análisis, respuesta y recuperación, notificación y organismos de respuesta, y simulación. Cierran el informe las conclusiones, las fuentes y un anexo con las 22 capturas y su huella SHA-256.

### Entorno de laboratorio y alcance

![imagen_0_1_topologia_laboratorio](figuras/imagen_0_1_topologia_laboratorio.png)

| Elemento | Datos observados en las capturas |
|---|---|
| Víctima | Windows 11 (versión 10.0.26200.9974), equipo **CISO**, cuenta **CISO\ciberseguridad** (administradora). IP 10.10.10.30 y 192.168.210.49. En el escenario corporativo equivale al puesto PC-USR-014. |
| Atacante / analista | Kali Linux, host **edu-5022**, usuario ciberseguridad, IP 10.10.10.100. |
| Artefacto | definitivo sin discord.bat · 8 043 bytes · 141 líneas · SHA-256 4cb3fb14d327d664… |
| Autorización | Máquinas virtuales propias, red aislada, sin acceso a producción. Snapshot previo a cada prueba. |

## 1. Prevención y concienciación

### 1.1 Riesgos y amenazas principales

La empresa carece de procedimientos, de modo que cualquier correo convincente puede convertirse en un acceso remoto. La matriz prioriza ocho riesgos por probabilidad e impacto; el phishing, el malware y el acceso remoto persistente son los que materializa este incidente.

![imagen_1_1_matriz_riesgos](figuras/imagen_1_1_matriz_riesgos.png)

### 1.2 Normas de seguridad para los puestos de trabajo

| Ámbito | Norma | Riesgo que mitiga |
|---|---|---|
| Privilegios | Usuarios sin derechos de administrador; elevación solo mediante cuenta separada y registrada. | Instalación de servicios (OpenSSH) con UAC |
| Ejecución | Control de aplicaciones (AppLocker/WDAC); bloquear .bat, .ps1, .js, .iso y macros desde correo y Descargas. | Ejecución del adjunto |
| Servicios y puertos | Línea base de servicios; prohibido el servidor SSH/RDP en puestos; alerta ante sshd nuevo. | Acceso remoto persistente |
| Firewall | Reglas de entrada gestionadas por GPO; los usuarios no crean reglas. | Reglas 22/TCP e ICMP del script |
| Identidad | MFA, gestor de contraseñas, contraseñas únicas y bloqueo por intentos fallidos. | Credenciales débiles |
| Claves SSH | Solo administradores autorizan claves; inventario y revisión trimestral de `authorized_keys`. | Claves del atacante |
| Correo | SPF, DKIM, DMARC, sandbox de adjuntos y etiqueta «EXTERNO». | Suplantación de RR. HH. |
| Datos | Mínimo privilegio en carpetas de clientes, DLP, cifrado en reposo y copias 3-2-1. | Fuga de datos RGPD |
| Parches y EDR | Actualizaciones mensuales; EDR/AV activo, con protección contra manipulación. | Malware y vulnerabilidades |
| Puesto físico | Bloqueo de pantalla a 5 min; BitLocker; USB restringido. | Robo y acceso físico |

### 1.3 Plan de formación y concienciación

| Fase | Destinatarios | Contenido | Frecuencia / métrica |
|---|---|---|---|
| Acogida | Nuevas incorporaciones | Política de seguridad, phishing, contraseñas y MFA | Al alta · test ≥ 80 % |
| Anual | Toda la plantilla (100) | Phishing, adjuntos peligrosos, ingeniería social, RGPD básico | Anual · asistencia 100 % |
| Simulacros de phishing | Toda la plantilla | Correos simulados de RR. HH., nóminas y paquetería | Trimestral · tasa de clics y de reportes |
| Reforzada | RR. HH., Finanzas, Dirección | Fraude del CEO, nóminas, datos personales | Semestral |
| Técnica | Informática | Respuesta, forense, Sysmon/Wazuh, runbooks | Semestral + simulacro |
| Tras incidente | Afectados + plantilla | Lección aprendida de INC-2026-0001 | En 30 días |

Indicadores de éxito: **tasa de clics** en simulacros por debajo del 5 %, **tasa de reporte** por encima del 60 % y tiempo medio de reporte inferior a 15 minutos.

### 1.4 Cartel sobre phishing y guía de buenas prácticas

![imagen_1_2_cartel_phishing](figuras/imagen_1_2_cartel_phishing.png)

![imagen_1_3_guia_3_momentos](figuras/imagen_1_3_guia_3_momentos.png)

### 1.5 Criptografía aplicada al incidente

Las piezas criptográficas aparecen en el incidente de forma directa: la clave del atacante es asimétrica (ed25519), el hash SHA-256 identifica el artefacto y protege la cadena de custodia, y SSH usa Diffie-Hellman y cifrado simétrico para proteger la sesión.

![imagen_1_4_criptografia_aplicada](figuras/imagen_1_4_criptografia_aplicada.png)

| Concepto | Para qué sirve | Dónde aparece en el caso |
|---|---|---|
| Cifrado simétrico (AES-256) | Una sola clave cifra y descifra; muy rápido, ideal para volúmenes de datos. | Cifra la sesión SSH tras el acuerdo de clave; BitLocker y copias de seguridad. |
| Cifrado asimétrico (RSA / ECC / ed25519) | Par de claves pública/privada: transporta claves, autentica y firma. | La clave *kali-windows* (ed25519) autentica al atacante sin contraseña. |
| Función hash (SHA-256) | Huella de 256 bits; cualquier cambio altera todo el valor (efecto avalancha). | Identifica el .bat como IOC y garantiza la integridad de las evidencias. |
| Certificado digital (X.509) | Vincula una identidad con una clave pública, firmado por una CA. | Los servidores y VPN de la empresa; revocación con CRL/OCSP. |
| Firma electrónica | Hash firmado con la clave privada: autoría e integridad. | Firmar scripts y correos de RR. HH. permitiría distinguir los legítimos. |
| PKI | Infraestructura de CA, emisión, renovación y revocación de certificados. | Revocación de certificados comprometidos en la contención. |
| Diffie-Hellman (ECDH) | Acuerdo de una clave compartida sobre un canal inseguro; da *forward secrecy*. | Handshake de SSH y TLS: la sesión de Kali usa clave efímera. |

**Práctica en Kali.** La generación del par ed25519 sí está capturada (cap. 3). Las pruebas con OpenSSL —cifrado AES, firma RSA, certificado y acuerdo DH— se detallan en el Anexo C con los comandos para ejecutarlas y capturarlas.

## 2. Detección y auditoría

### 2.1 Clasificación y gravedad

| Criterio | Valoración |
|---|---|
| Tipo de incidente | Phishing con ejecución de código + acceso no autorizado con persistencia (TA: T1566, T1204, T1098.004, T1543.003, T1021.004). |
| Confidencialidad | ALTA: el atacante dispone de shell y puede alcanzar carpetas con datos de clientes. |
| Integridad | MEDIA: se modificaron servicios, firewall y claves de autenticación. |
| Disponibilidad | BAJA por ahora; aumentaría si el acceso se usara para desplegar ransomware. |
| Alcance | 1 equipo confirmado; resto de destinatarios del correo por verificar. |
| **Gravedad global** | **ALTA**: persistencia confirmada, riesgo RGPD y suplantación de un departamento interno. |

### 2.2 Sistemas y servicios potencialmente afectados

![imagen_2_1_sistemas_afectados](figuras/imagen_2_1_sistemas_afectados.png)

### 2.3 Herramientas de detección y monitorización

![imagen_2_2_telemetria_deteccion](figuras/imagen_2_2_telemetria_deteccion.png)

| Herramienta | Uso en este incidente |
|---|---|
| Defender / EDR | Alertas del antivirus y aislamiento del equipo desde la consola. |
| Sysmon | ID 1 (procesos: cmd.exe y powershell.exe lanzados por el .bat), ID 3 (conexiones), ID 11 (ficheros creados). |
| Wazuh (SIEM/XDR) | Correlación y reglas Sigma: «servicio sshd nuevo» (7045) + «regla de firewall nueva» (4946) + 22/TCP en escucha = alerta alta. |
| Wireshark / Zeek / Suricata | Captura del tráfico 22/TCP y detección de sesiones SSH desde un puesto. |
| netstat / PowerShell | Verificación manual en el equipo (cap. 7). |
| nmap (desde Kali) | Comprobar el puerto antes y después de la contención: `nmap -p22 -sV 10.10.10.30`. |

### 2.4 Registros que se consultan

| Fuente | Qué se busca | Eventos / comando |
|---|---|---|
| Antivirus (Defender) | Detecciones del adjunto y bloqueos | 1116, 1117; Get-MpThreatDetection |
| Seguridad de Windows | Inicios de sesión, procesos nuevos, cambios de firewall, accesos a carpetas | 4624/4625, 4688, 4697, 4946-4948, 5145 |
| Sistema de Windows | Servicio nuevo y cambios de estado de sshd | 7045, 7036 |
| OpenSSH/Operational | Autenticaciones SSH: «Accepted publickey» y origen | Get-WinEvent -LogName OpenSSH/Operational |
| Firewall del equipo | Reglas creadas y conexiones permitidas al 22 | 4946, 5156; Get-NetFirewallRule |
| Red / proxy / DNS | Conexiones salientes a IP y dominio sospechosos; volumen | Logs del firewall perimetral, proxy y DNS |
| Correo | Quién recibió el mensaje, quién abrió el adjunto | Traza de mensajes de la pasarela |

#### Detección real en el laboratorio

El indicio más claro es el estado del puerto 22 en la víctima: escucha en todas las interfaces y una sesión establecida con la IP del atacante (cap. 7).

![Captura 7](evidencias/capturas/cap07.png)

*Captura 7.* `netstat -ano | findstr ":22"`: LISTENING en 0.0.0.0:22 y [::]:22 (PID 10236) y ESTABLISHED entre 10.10.10.30:22 y 10.10.10.100:54168.

Consulta de apoyo para identificar el proceso y los eventos asociados:

```powershell
Get-Process -Id 10236 | Select-Object Id,ProcessName,Path
Get-WinEvent -FilterHashtable @{LogName='System';Id=7045} | Select -First 5 TimeCreated,Message
Get-WinEvent -LogName 'OpenSSH/Operational' -MaxEvents 20 | Format-List TimeCreated,Message
Get-NetFirewallRule -Enabled True -Direction Inbound | ? DisplayName -match 'ssh|ping'
```

### 2.5 Investigación OSINT de IP y dominios

Se parte de dos indicadores del escenario: la IP  y el dominio `rrhh-portal-empresa.example`. Ambos pertenecen a rangos reservados para documentación, por lo que no tienen datos públicos reales; la metodología es la que se aplicaría con indicadores reales. La IP del laboratorio 10.10.10.100 es privada (RFC 1918): su análisis es interno y no admite OSINT.

| Paso | Técnica | Herramienta / comando |
|---|---|---|
| 1 | Titularidad y rango de la IP | whois 203.0.113.45 · RDAP · bgp.he.net |
| 2 | Reputación y reportes | VirusTotal, AbuseIPDB, AlienVault OTX, GreyNoise |
| 3 | Servicios expuestos | Shodan / Censys (SSH en 22/TCP, banners) |
| 4 | Dominio: registro y antigüedad | whois, historial de DNS (SecurityTrails), certificados en crt.sh |
| 5 | Resolución y correo | dig A/MX/TXT; comprobar SPF, DKIM y DMARC del dominio suplantado |
| 6 | Contenido del sitio | urlscan.io, sin visitarlo desde un equipo de producción |
| 7 | Correlación | Registrar IOC en la ficha y bloquearlos en firewall, proxy y DNS |

### 2.6 Ficha de registro del incidente

| Campo | Valor |
|---|---|
| ID | INC-2026-0001 |
| Fecha y hora de detección  · Detectado por el departamento de informática (alerta de Defender y conexiones salientes) |
| Reportado por | [rellenar: nombre del trabajador / informática] |
| Tipo y vector | Phishing (adjunto) → ejecución de script → acceso remoto SSH con persistencia |
| Gravedad / prioridad | ALTA / P1 |
| Equipo afectado | CISO (PC-USR-014 en el escenario) · Windows 11 · 10.10.10.30 · cuenta CISO\ciberseguridad |
| Origen del acceso | 10.10.10.100 (Kali «edu-5022») · clave pública «kali-windows» |
| Artefacto | definitivo sin discord.bat · SHA-256 4cb3fb14d327d66424c2b5d3bb7db8308864449800727183db0d2c30be6feb73 |
| IOC | Servicio sshd (7045/4697); reglas OpenSSH-LocalSubnet, OpenSSH-Server-In-TCP y Allow-Ping-ICMPv4; capability OpenSSH.Server~~~~0.0.1.0; clave ssh-ed25519 …seX0SJh «kali-windows»; fichero C:\ProgramData\OpenSSH-Install-Report.txt |
| Acciones realizadas | Servicio detenido y deshabilitado; reglas eliminadas; regla BLOCK-OPENSSH-22; capability retirada; clave eliminada; contraseña restablecida |
| Estado | Contenido y erradicado en el equipo; pendiente reinicio, barrido de red y monitorización 30 días |
| Responsable | [Nombre de responsable] · Responsable de ciberseguridad |

## 3. Investigación y análisis

### 3.1 Evidencias a recopilar y orden de volatilidad

Se sigue el RFC 3227: primero lo que antes se pierde. Por eso **no se apaga el equipo** antes de capturar la memoria, donde pueden estar el proceso del script, las claves de sesión y las conexiones activas.

![imagen_3_1_volatilidad_rfc3227](figuras/imagen_3_1_volatilidad_rfc3227.png)

| Evidencia | Cómo se adquiere | Qué aporta en este caso |
|---|---|---|
| RAM | WinPmem o DumpIt hacia un disco externo | Procesos cmd/powershell, sesión SSH, claves |
| Red y ARP/DNS | netstat -ano, arp -a, ipconfig /displaydns | Sesión con 10.10.10.100, puerto 22 |
| Procesos, servicios, tareas | Get-Process, Get-Service, schtasks /query | sshd, PID 10236, persistencia adicional |
| Event Logs (.evtx) | wevtutil epl o copia de C:\Windows\System32\winevt\Logs | 7045, 4946, 4688, OpenSSH/Operational |
| .eml, adjunto y BAT | Exportar el correo original y el archivo sin abrirlo | Cabeceras, enlace con RR. HH. falso, hash del script |
| Ficheros de claves | Copia de ssh\administrators_authorized_keys y .ssh\authorized_keys | Clave del atacante (prueba de persistencia) |
| Informe del script | C:\ProgramData\OpenSSH-Install-Report.txt | IP y estado del servicio que el atacante recibió |
| Imagen de disco | FTK Imager / dd con bloqueador de escritura | Análisis offline |
| Logs perimetrales y pcap | Firewall, proxy, DNS; tcpdump/Wireshark | Conexiones salientes y entrantes |

### 3.2 Preservación de la integridad

- Trabajar siempre sobre **copias**; el original se precinta y no se vuelve a abrir.

- Calcular el SHA-256 en la adquisición y comprobarlo en cada copia y traspaso.

- Soportes de solo lectura o con bloqueador de escritura; registro de fecha, hora y huso horario (UTC).

- Hash de todo el paquete de evidencias en un fichero firmado (`evidencias/hashes.txt`).

- No ejecutar el .bat en ningún equipo de análisis; solo análisis estático o en la VM con snapshot.

### 3.3 Investigación del correo electrónico

| Comprobación | Qué indica phishing |
|---|---|
| Cabecera *From* y *Return-Path* | Nombre de RR. HH. pero dominio distinto (p. ej. rrhh@empresa-nominas.example). |
| *Reply-To* | Dirección de respuesta diferente a la del remitente. |
| Cadena *Received* | Primer salto desde un servidor externo, no desde el correo corporativo. |
| Autenticación | SPF/DKIM/DMARC en fail o none en *Authentication-Results*. |
| Cuerpo y enlaces | Urgencia, enlace cuyo destino real no coincide con el texto. |
| Adjunto | Documento que lleva o descarga un script; extensiones .bat, .docm, .zip, .iso. |
| Alcance | Búsqueda por asunto/remitente en la pasarela: quién lo recibió, abrió y reenvió; retirada del buzón. |

```bash
# Exportar cabeceras y calcular huellas del correo y del adjunto (en Kali, sobre copias)
grep -iE "^(From|Return-Path|Reply-To|Received|Authentication-Results):" correo.eml
sha256sum correo.eml adjunto.docx
```

### 3.4 Análisis del archivo malicioso (análisis estático)

El archivo es un script por lotes de **8 043 bytes y 141 líneas**. No se ofusca ni descarga nada, pero es una **puerta trasera** hecha con herramientas legítimas de Windows (*living off the land*), y por ello difícil de detectar con una firma de antivirus. Se analizó sin ejecutarlo en el equipo de análisis. Fases reales del script:

| Fase | Qué hace el script | Técnica MITRE ATT&CK | Rastro / IOC |
|---|---|---|---|
| 0. Presentación | Muestra la ventana como «INSTALADOR SSH WINDOWS» con aspecto de instalador legítimo. | — | Ventana «INSTALADOR SSH WINDOWS» |
| 1. Elevación | `net session`; si falla, se relanza con `Start-Process -Verb RunAs`. | T1204.002 (ejecución por el usuario), T1548 | Solicitud de UAC; 4688 |
| 2. Instalación | `Add-WindowsCapability OpenSSH.Server` con `-ExecutionPolicy Bypass`. | T1059.001 / T1059.003 | Capability OpenSSH.Server~~~~0.0.1.0 |
| 3. Servicio | `Set-Service sshd -StartupType Automatic; Start-Service sshd`. | T1543.003 | 7045 / 7036; sshd en automático |
| 4. **Clave pública** | Detecta al usuario con sesión y, si es administrador, escribe la clave *ssh-ed25519 …seX0SJh kali-windows* en `C:\ProgramData\ssh\administrators_authorized_keys` (si no, en `~\.ssh\authorized_keys`); ajusta ACL con icacls y reinicia sshd. | **T1098.004** (SSH Authorized Keys), T1078.003 | Línea *kali-windows* en ambos ficheros |
| 5. Firewall | Reglas `OpenSSH-LocalSubnet` (22/TCP) y `Allow-Ping-ICMPv4`, perfil Private, solo LocalSubnet. | T1562.004 | 4946; reglas nuevas |
| 6. Verificación e informe | Comprueba el 22/TCP en escucha, lista las IP y crea `C:\ProgramData\OpenSSH-Install-Report.txt`. | T1082, T1016 | Fichero de informe; listado de IP |
| 7. Acceso remoto | Quien posee la clave privada entra por SSH sin contraseña. | T1021.004 | Sesión ESTABLISHED en 22/TCP |

![imagen_3_3_analisis_bat_mitre](figuras/imagen_3_3_analisis_bat_mitre.png)

> [!NOTE]
> **Hallazgo clave:** el script no roba datos por sí mismo. Su peligro es **operativo**: deja una vía de entrada autenticada, persistente y que sobrevive al reinicio, con permisos de administrador. El «resumen» que se mostraría a un usuario («Instalación correcta») oculta que ha cedido el control del equipo a quien tenga la clave privada.

**Nota sobre los diagramas.** El diagrama 3.3 representa las seis fases principales; la inyección de la clave (fase 4 de la tabla) es la que convierte el script en una puerta trasera. En los SVG se corrigieron el hash, el tamaño y las reglas para que coincidan con el archivo real.

### 3.5 Análisis de las conexiones sospechosas

La secuencia siguiente reconstruye lo que hizo el atacante a partir de las pruebas del laboratorio. Primero genera su par de claves en Kali (la clave pública es exactamente la que lleva el script):

![Captura 3](evidencias/capturas/cap03.png)

*Captura 3.* Kali: `ssh-keygen -t ed25519 -C "kali-windows"` y `cat ~/.ssh/id_ed25519.pub`: la clave ssh-ed25519 …seX0SJh coincide con la incrustada en el .bat.

Ejecución del script en la víctima: se detecta una cuenta administradora, se instala la clave en `administrators_authorized_keys`, se configura el firewall y se comprueba el puerto 22.

![Captura 1](evidencias/capturas/cap01.png)

*Captura 1.* Ejecución del script (pasos 1/6 a 6/6) con la cuenta CISO\ciberseguridad. Es el rastro «visible» que el usuario habría visto al abrir el archivo.

![Captura 2](evidencias/capturas/cap02.png)

*Captura 2.* Resultado: «INSTALACION CORRECTA», servicio sshd en estado Running, IP 192.168.210.49 y 10.10.10.30, e informe generado en C:\ProgramData\OpenSSH-Install-Report.txt.

A continuación, el atacante conecta desde Kali con su clave privada, sin contraseña, y obtiene una shell de CMD en la víctima:

![Captura 4](evidencias/capturas/cap04.png)

*Captura 4.* Kali: `ssh ciberseguridad@10.10.10.30` (autenticación por clave).

![Captura 5](evidencias/capturas/cap05.png)

*Captura 5.* Shell obtenida: `ciberseguridad@CISO C:\Users\ciberseguridad>`.

Ya dentro, enumera el perfil del usuario con `tree`. Aparecen *.ssh*, Desktop, Documents y Downloads: es la fase de reconocimiento previa a buscar documentos o credenciales.

![Captura 6](evidencias/capturas/cap06.png)

*Captura 6.* Reconocimiento del perfil con `tree` (T1083, descubrimiento de ficheros y directorios).

| Conexión | Origen → destino | Valoración |
|---|---|---|
| Sesión SSH de entrada | 10.10.10.100:54168 → 10.10.10.30:22 (PID 10236) | Maliciosa: origen no autorizado, autenticada con la clave inyectada |
| Escucha 22/TCP | 0.0.0.0:22 y [::]:22 | Servicio no autorizado en un puesto de trabajo |
| ICMP entrante | LocalSubnet → equipo | Permitido por la regla Allow-Ping-ICMPv4: facilita el descubrimiento |
| Tráfico saliente (escenario) | Equipo → 203.0.113.45 / rrhh-portal-empresa.example | Indicadores de la sospecha de exfiltración; por verificar en el proxy |

### 3.6 Cadena de custodia

![imagen_3_2_cadena_custodia_sha256](figuras/imagen_3_2_cadena_custodia_sha256.png)

Cada traspaso se registra en `plantillas/cadena_custodia.md`, con fecha y hora, quién entrega, quién recibe, motivo, hash verificado y firma. Plantilla en el Anexo B.

### 3.7 Cálculo del SHA-256 y su utilidad

El SHA-256 del archivo analizado es:

`4cb3fb14d327d66424c2b5d3bb7db8308864449800727183db0d2c30be6feb73`

```powershell
# Windows (PowerShell)
Get-FileHash ".\definitivo sin discord.bat" -Algorithm SHA256
# Kali
sha256sum "definitivo sin discord.bat"
```

- **Integridad:** si la copia de trabajo da el mismo hash, es idéntica bit a bit al original.

- **Identificación:** sirve como IOC para buscar el mismo archivo en otros equipos (Defender, EDR, Wazuh, VirusTotal).

- **No repudio de la evidencia:** demuestra que no se alteró desde la adquisición.

- **Limitación:** cualquier cambio de un byte genera otro hash; por eso también se buscan IOC de comportamiento (servicio, reglas, clave).

*El hash se ha calculado sobre el archivo entregado. Debe repetirse en el equipo del laboratorio y adjuntar la captura (véase Anexo C).*

## 4. Respuesta y recuperación

El procedimiento sigue el ciclo NIST SP 800-61. Su regla de oro es **preservar las evidencias antes de modificar nada**; en el laboratorio se hizo con snapshot previo, y en un caso real habría precedido a todo lo que sigue la captura de RAM y el hash del script y de los ficheros de claves.

![imagen_4_1_ciclo_nist](figuras/imagen_4_1_ciclo_nist.png)

### 4.1 Procedimiento de actuación

| Fase | Acción | Responsable | Plazo |
|---|---|---|---|
| Aislamiento | Aislar el equipo con EDR o VLAN de cuarentena; no apagar. En laboratorio: bloquear el 22/TCP. | Administrador / SOC | &lt; 15 min |
| Bloqueo | Bloquear en firewall, proxy y DNS la IP y el dominio; bloquear el 22/TCP entrante en todos los puestos. | Redes | &lt; 1 h |
| Revocación | Eliminar claves SSH, restablecer contraseñas, revocar sesiones y certificados (CRL/OCSP). | Identidad | &lt; 2 h |
| Eliminación | Detener y deshabilitar sshd, quitar reglas, desinstalar OpenSSH.Server, borrar el script. | Sistemas | &lt; 4 h |
| Recuperación | Restaurar desde imagen limpia o copia verificada; reincorporar por fases. | Sistemas | 4-24 h |
| Prevención | GPO, AppLocker, línea base de servicios, reglas Sigma, formación. | Seguridad | 30 días |

### 4.2 Aislamiento y detección de la sesión

Se identifica la sesión activa (cap. 7) y se corta el servicio que la sostiene. Primero se detiene y deshabilita `sshd` para cerrar la sesión y evitar que se reinicie.

![Captura 8](evidencias/capturas/cap08.png)

*Captura 8.* `Stop-Service sshd -Force` y `Set-Service sshd -StartupType Disabled` (PowerShell como administrador).

### 4.3 Bloqueo y eliminación de reglas de firewall

El script creó dos reglas propias; la instalación de OpenSSH añadió además la regla `OpenSSH-Server-In-TCP`, activa en el perfil Private. Se eliminan las tres y se verifica con una consulta vacía.

![Captura 9](evidencias/capturas/cap09.png)

*Captura 9.* Eliminación de `OpenSSH-LocalSubnet` y `Allow-Ping-ICMPv4`.

![Captura 10](evidencias/capturas/cap10.png)

*Captura 10.* Auditoría de `OpenSSH-Server-In-TCP` (Enabled: True, Inbound, Allow), eliminación y comprobación de que ya no existe.

![Captura 11](evidencias/capturas/cap11.png)

*Captura 11.* `Get-Service sshd`: estado **Stopped**.

Como defensa en profundidad se crea una regla de **bloqueo explícito** para el 22/TCP en todos los perfiles. Una regla Block prevalece sobre las reglas Allow, de modo que impide una reinstalación silenciosa del servicio.

![Captura 12](evidencias/capturas/cap12.png)

*Captura 12.* `New-NetFirewallRule -Name "BLOCK-OPENSSH-22" -Direction Inbound -Protocol TCP -LocalPort 22 -Action Block -Profile Any`.

![Captura 13](evidencias/capturas/cap13.png)

*Captura 13.* Segunda comprobación de parada y deshabilitado de sshd (se repite para asegurar el estado).

### 4.4 Eliminación de la amenaza: desinstalar OpenSSH

![Captura 14](evidencias/capturas/cap14.png)

*Captura 14.* Creación de la regla de bloqueo y desinstalación con `Remove-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0`.

![Captura 15](evidencias/capturas/cap15.png)

*Captura 15.* Verificación final de la regla BLOCK-OPENSSH-22 (Enabled, Block, Inbound) y de sshd en estado Stopped.

> [!WARNING]
> **Observación.** Tras retirar la capability, `Get-Service sshd` sigue listando el servicio en estado Stopped. Es habitual que la eliminación del componente se complete tras un **reinicio**; se recomienda reiniciar y comprobar que `Get-WindowsCapability -Online -Name OpenSSH.Server*` devuelve NotPresent.

### 4.5 Revocación de credenciales: la clave del atacante

Es la parte más importante: si solo se parase el servicio y la clave siguiera autorizada, cualquier reinstalación de OpenSSH devolvería el acceso al atacante. Se audita primero en los perfiles de usuario y luego en los dos ficheros relevantes:

![Captura 16](evidencias/capturas/cap16.png)

*Captura 16.* Auditoría por perfiles: se encuentra la clave *kali-windows* en C:\Users\ciberseguridad\.ssh\authorized_keys.

![Captura 18](evidencias/capturas/cap18.png)

*Captura 18.* Auditoría ampliada: la clave está en **ambos** ficheros, el del usuario y C:\ProgramData\ssh\administrators_authorized_keys (el que aplica a los administradores).

![Captura 17](evidencias/capturas/cap17.png)

*Captura 17.* Primer script de limpieza por perfil: conserva todas las líneas salvo la de la clave.

![Captura 19](evidencias/capturas/cap19.png)

*Captura 19.* Script definitivo: filtra la línea de la clave en los dos ficheros. Resultado: **[ELIMINADA]** en ambos.

![Captura 22](evidencias/capturas/cap22.png)

*Captura 22.* Reauditoría: el fichero del usuario ya no muestra ninguna línea «Clave:». La comprobación confirma la eliminación.

> [!NOTE]
> **Mejora recomendada.** Tras el filtrado quedan ficheros vacíos. Lo más limpio es **eliminarlos** (`Remove-Item`) después de copiarlos como evidencia, revisar `C:\ProgramData\ssh\sshd_config` y borrar la carpeta `C:\ProgramData\ssh` con sus claves de host.

#### Restablecimiento de la contraseña de la cuenta afectada

Como la cuenta *ciberseguridad* estuvo bajo control del atacante, se revisan las cuentas locales y se establece una contraseña nueva (en un entorno de dominio: restablecer y forzar cierre de sesiones, y rotar las credenciales de cualquier cuenta de servicio que se haya usado en el equipo).

![Captura 20](evidencias/capturas/cap20.png)

*Captura 20.* `net user`: cuentas Administrador, ciberseguridad, DefaultAccount, Invitado y WDAGUtilityAccount.

![Captura 21](evidencias/capturas/cap21.png)

*Captura 21.* `net user ciberseguridad *`: restablecimiento de contraseña de forma interactiva (sin dejarla en el historial).

### 4.6 Recuperación de los sistemas y servicios

- **Fase 1 (4-6 h):** servicios críticos con equipos limpios (imagen dorada o copia verificada por hash).

- **Fase 2:** resto de puestos tras el barrido de IOC (hash, sshd, claves, reglas) en toda la red.

- **Criterio de reincorporación:** sin sshd, sin reglas OpenSSH-*, sin claves ajenas, parches al día y EDR operativo.

- **Monitorización reforzada 30 días** con reglas Wazuh/Sigma y revisión diaria de la telemetría.

- **Verificación desde Kali:** `nmap -p22 10.10.10.30` debe mostrar el puerto filtrado o cerrado, y `ssh` debe fallar.

### 4.7 Medidas para evitar nuevos incidentes

- AppLocker/WDAC para impedir la ejecución de .bat y scripts desde Descargas y correo; ASR de Defender.

- Los usuarios no administran: la cuenta de uso diario no debe pertenecer al grupo Administradores.

- GPO que impida crear reglas de firewall locales y alerta Wazuh ante **7045 de sshd** y **4946**.

- Control de cambios sobre `authorized_keys` con vigilancia de integridad (FIM) en C:\ProgramData\ssh.

- Filtro de correo con sandbox, SPF/DKIM/DMARC en reject y botón «Reportar phishing».

- Segmentación de red y prohibición de 22/TCP entre puestos de trabajo.

### 4.8 Ciberresiliencia: anticipar, resistir, recuperar, evolucionar

![imagen_4_2_ciberresiliencia](figuras/imagen_4_2_ciberresiliencia.png)

| Principio | Aplicación al incidente |
|---|---|
| Anticipación | Inteligencia de INCIBE y CCN-CERT, inventario de servicios, regla «sshd nuevo» y simulacros de phishing. |
| Resistencia | MFA, mínimo privilegio, bloqueo de scripts y firewall gestionado: el .bat no habría podido instalar OpenSSH. |
| Recuperación | Copias 3-2-1, RTO/RPO definidos, imágenes doradas y runbooks de restauración por fases. |
| Evolución | Informe de lecciones aprendidas a los 10 días, MTTD/MTTR y formación basada en este caso. |

## 5. Notificación y organismos de respuesta

### 5.1 Modelo de comunicación interna

La comunicación sigue tres principios: **hechos antes que hipótesis**, un único canal y un portavoz, y mensajes distintos según el destinatario. Se usa un esquema de actualización periódica (cada 2 horas durante la crisis).

| Destinatario | Contenido | Canal | Cuándo |
|---|---|---|---|
| Dirección y DPO | Hechos, impacto potencial en datos de clientes, decisiones pendientes | Llamada + correo cifrado | &lt; 1 h; después cada 2 h |
| Equipo de respuesta | Tareas, estado de contención, IOC nuevos | Canal seguro de crisis | Continuo |
| Plantilla | Qué hacer y qué no: no abrir el correo, no reenviarlo, reportar a Ext. 100 | Correo + intranet | Tras la contención inicial |
| Clientes y afectados | Solo si el riesgo es alto (art. 34): qué datos, qué riesgo y qué hacer | Correo/carta revisados por el DPO | Sin dilación indebida |
| Proveedores / autoridades | Solicitud de apoyo técnico y notificaciones obligatorias | Canales oficiales | Según plazo |

**Plantilla del mensaje a Dirección:**

> [!NOTE]
> «**Asunto: [CONFIDENCIAL] Incidente INC-2026-0001.** Hemos detectado el acceso remoto no autorizado a un equipo corporativo tras un correo fraudulento que suplantaba a RR. HH. El acceso está contenido y se ha eliminado el servicio y la clave del atacante. Estamos verificando si se accedió a datos de clientes. Se ha informado al DPO. Próxima actualización a las [hora]. Se pide: no reenviar el correo y avisar al Ext. 100 si alguien abrió el adjunto.»

### 5.2 Cuándo notificar una brecha a la AEPD

![imagen_5_1_notificacion_rgpd](figuras/imagen_5_1_notificacion_rgpd.png)

- **Art. 33 RGPD.** El responsable debe notificar a la AEPD **sin dilación indebida y, a ser posible, en 72 horas** desde que tiene constancia, salvo que sea improbable que la brecha suponga un riesgo para los derechos y libertades de las personas.

- **Se notifica** cuando hay acceso o posible exfiltración de datos personales de clientes (nombres, DNI, contactos, datos económicos). La notificación puede hacerse **por fases**: inicial y ampliación.

- **Art. 34.** Si el riesgo es **alto**, también hay que comunicarlo a los afectados, en lenguaje claro.

- **Art. 33.5.** Toda brecha se documenta internamente, se notifique o no (hechos, efectos y medidas).

- **Encargados del tratamiento.** Deben avisar al responsable sin dilación indebida.

> [!NOTE]
> **Aplicación al caso.** Hoy hay un acceso interactivo confirmado a un equipo, pero no prueba de acceso a ficheros de clientes (cap. 6 muestra un reconocimiento del perfil). El DPO valorará con los logs 5145 y del proxy. Si no se puede descartar el acceso a la carpeta de clientes, la decisión prudente es **notificar por fases dentro de las 72 horas**. Si el DPO concluye que el riesgo es improbable, se documenta la decisión y su motivación.

Si la empresa estuviera sujeta a la **Directiva NIS2** (entidad esencial o importante), existirían obligaciones adicionales de notificación al CSIRT/autoridad competente, con alerta temprana en 24 horas. Debe verificarse el estado de la transposición española y el sector.

### 5.3 Organismos CERT/CSIRT y sus funciones

Un CSIRT/CERT coordina la respuesta técnica, difunde alertas, ayuda a analizar el incidente y sirve de punto de contacto de confianza. No sustituyen a la AEPD ni a las obligaciones legales de notificación.

| Equipo | Ámbito | Funciones principales | Uso por esta empresa |
|---|---|---|---|
| **INCIBE-CERT** (España) | Ciudadanía, empresas y entidades privadas | Atención de incidentes (línea 017), alertas, guías, coordinación con otros CSIRT | **Primer contacto** como empresa privada |
| **CCN-CERT** (España) | Sector público y entidades de interés estratégico | Respuesta a incidentes, alerta temprana, guías CCN-STIC y notificación mediante LUCÍA | Referencia técnica; apoyo si es proveedora del sector público |
| **CERT-EU** (UE) | Instituciones y organismos de la UE | Alertas, coordinación europea, intercambio de información | Referencia / sólo si presta servicios a la UE |
| **FIRST** | Foro mundial de equipos de respuesta | Comunidad, formación, estándares (p. ej. CVSS) y contactos entre CSIRT | Referencia y formación |

**Investigación realizada.** INCIBE-CERT se contrastó con su web y con la normativa que lo reconoce (RDL 12/2018 y RD 43/2021): es el CSIRT de referencia para ciudadanos y entidades de derecho privado, y para una empresa no obligada por NIS/ENS la notificación es voluntaria pero recomendable. CCN-CERT es el CSIRT de referencia del sector público (notifica mediante la herramienta LUCÍA). CERT-EU y FIRST se describen a nivel general. Los canales y teléfonos pueden cambiar: se verifican en la web de cada organismo antes de usarlos.

## 6. Simulación de la reunión del equipo de respuesta

Se simula la reunión del comité de incidentes. Participantes: **Responsable de ciberseguridad** (modera), **Analista DFIR**, **Administrador de sistemas**, **DPO** y **Dirección**. En cada *inyecto* se presenta la situación, la decisión adoptada y su justificación. Referencia: diagrama de decisiones.

![imagen_6_1_cronograma_inyectos](figuras/imagen_6_1_cronograma_inyectos.png)

### T+0 · Situación inicial

**Analista:** «Hay un sshd no autorizado, una sesión desde 10.10.10.100 y una clave *kali-windows* en los authorized_keys». **Responsable:** «Capturamos RAM y hash antes de tocar nada; después, contención». **Decisión:** aislar sin apagar, capturar evidencias, bloquear IOC y cortar sshd. **Justificación:** se preserva primero y se modifica después.

### Inyecto 1 · Se descubre otro equipo infectado (PC-FIN-007)

**Situación.** Un barrido por hash y por servicio sshd localiza un segundo equipo en Finanzas. **Debate.** El administrador propone limpiar solo ese equipo; el analista advierte de que el atacante podría tener la misma clave en más. **Decisión.** Barrido en toda la red con los IOC (hash, sshd, reglas OpenSSH-*, `authorized_keys` con «kali-windows»), revisión de los inicios de sesión del primer usuario y restablecimiento de credenciales en ambos equipos. **Justificación.** Si solo se limpia uno, el atacante conserva el acceso por el otro.

### Inyecto 2 · Indicios de extracción de información (2,3 GB salientes)

**Situación.** El proxy muestra 2,3 GB hacia la IP sospechosa y lecturas masivas (5145) en la carpeta de clientes. **Debate.** Dirección pregunta si hay que esperar a tener la certeza; el DPO recuerda el plazo del art. 33. **Decisión.** Notificar a la AEPD en menos de 72 h **por fases**, valorar la comunicación a afectados, contactar con INCIBE-CERT y activar conservación de logs. **Justificación.** Es preferible notificar por fases que incumplir el plazo; la ampliación se envía cuando se conozca el alcance.

### Inyecto 3 · El atacante mantiene acceso a la infraestructura

**Situación.** Siguen los intentos de acceso desde IP nuevas y aparece una cuenta de servicio sospechosa. **Debate.** El administrador quiere cambiar contraseñas por oleadas. **Decisión.** Rotación **coordinada** de credenciales (krbtgt dos veces), desactivar la cuenta sospechosa, filtrar el tráfico de salida (egress), buscar claves SSH ajenas y reforzar la monitorización. **Justificación.** Se cambia todo a la vez y tras localizar la persistencia; por partes, el atacante vuelve a entrar con las credenciales que aún no se han rotado.

### Inyecto 4 · La dirección solicita recuperar los servicios inmediatamente

**Situación.** Dirección exige restablecer el servicio ya. **Decisión.** Recuperación por fases: servicios críticos en 4-6 h con equipos limpios; el resto tras el barrido y con monitorización durante 30 días; informe a Dirección cada 2 h. **Justificación.** Se equilibra continuidad y riesgo: solo se restaura sobre un entorno limpio y copias fiables; restaurar sobre un sistema comprometido reabriría la brecha.

### Cierre de la reunión: decisiones, responsables y plazos

| Acción | Responsable | Plazo |
|---|---|---|
| Barrido de IOC en toda la red | Administrador | Inmediato |
| Notificación AEPD fase 1 + contacto con INCIBE-CERT | DPO | &lt; 72 h |
| Rotación coordinada de credenciales | Identidad | Hoy, 22:00 |
| Plan de recuperación por fases | Sistemas | Hoy |
| Informe de lecciones aprendidas | Responsable de ciberseguridad | + 10 días |

## Conclusiones

- El incidente se resuelve en tres planos: **técnico** (servicio, firewall, clave y credenciales), **legal** (RGPD y organismos) y **organizativo** (formación, roles y procedimientos).

- El script no destruye ni roba por sí mismo, pero **concede el control remoto persistente**; la pieza crítica es la **clave pública inyectada**, que había que localizar y eliminar en los dos ficheros `authorized_keys` o el acceso seguiría vivo.

- Cada acción del atacante tuvo su contramedida documentada con captura: instalación, servicio, firewall, clave y cuenta.

- Mejoras inmediatas: AppLocker/WDAC, usuarios sin privilegios de administrador, alerta Wazuh ante sshd nuevo (7045), FIM sobre `authorized_keys` y simulacros de phishing.

- Limitaciones: el laboratorio simula el correo y la exfiltración; los datos de OSINT, los logs de Windows y las pruebas con OpenSSL se completan siguiendo el Anexo C.

### Herramientas utilizadas y resultados

| Herramienta | Uso | Resultado |
|---|---|---|
| PowerShell / CMD (Windows) | netstat, Get-Service, Get-NetFirewallRule, Remove-*, New-NetFirewallRule | Detección y contención verificadas |
| Kali Linux · OpenSSH | ssh-keygen, ssh | Reproducción del acceso del atacante |
| Scripts de auditoría de claves | Búsqueda y filtrado de *kali-windows* | Clave eliminada en 2 ficheros |
| sha256sum / Get-FileHash | Integridad e IOC | SHA-256 del artefacto |
| Sysmon, Wazuh, Wireshark | Detección y análisis (diseño) | Reglas y fuentes definidas |

### Fuentes consultadas

- INCIBE-CERT, respuesta a incidentes. incibe.es/incibe-cert/incidentes/respuesta-incidentes · RDL 12/2018 y RD 43/2021 (BOE)

- AEPD, Sede electrónica: notificación de brechas de datos personales. aepd.es

- Reglamento (UE) 2016/679 (RGPD), arts. 33 y 34. eur-lex.europa.eu

- INCIBE-CERT. incibe.es/incibe-cert · CCN-CERT. ccn-cert.cni.es · CERT-EU. cert.europa.eu · FIRST. first.org

- NIST SP 800-61 (Computer Security Incident Handling Guide), Rev. 2 y Rev. 3. csrc.nist.gov

- RFC 3227, Guidelines for Evidence Collection and Archiving. rfc-editor.org

- MITRE ATT&CK: T1098.004, T1543.003, T1562.004, T1021.004, T1204.002. attack.mitre.org

- Microsoft Learn: OpenSSH Server en Windows; administrators_authorized_keys. learn.microsoft.com

- Microsoft Learn: eventos de seguridad 4688, 4697, 4946-4948, 5145 y 7045; Sysmon (Sysinternals)

- Material y diagramas del propio trabajo (imágenes 0.1 a 7.1).

## Anexo A · Índice de capturas y huella SHA-256

Cada captura se identifica con su huella para demostrar que no se ha alterado tras la adquisición. Los ficheros están en `evidencias/capturas/` y los hashes en `evidencias/hashes.txt`.

| Cap. | Contenido | SHA-256 (primeros 24 caracteres) |
|---|---|---|
| 01 | Ejecución del .bat (6 pasos) | `0b19d24e1376d20eb36c64ac` |
| 02 | Instalación correcta, IP, informe | `06f489429053c804086b0f77` |
| 03 | Kali: clave ed25519 | `5cb810b4fe63d3c1fea50b42` |
| 04 | Kali: ssh al equipo | `6845ecd8f61a49eea2841f08` |
| 05 | Shell obtenida | `1f85f4e0d11843c20d0f437a` |
| 06 | Reconocimiento (tree) | `dbb263e5b3455e8d84d5a383` |
| 07 | netstat: escucha y sesión | `39794b047b6d27e42b218908` |
| 08 | Stop/Disable sshd | `6d4f934025ca553c45323769` |
| 09 | Borrado de 2 reglas | `19438f450adea7dd5591c1c4` |
| 10 | Auditoría y borrado regla OpenSSH-Server-In-TCP | `0a849d7b5c7e2b5b64f0beac` |
| 11 | sshd Stopped | `c597aab3236024dfd30a4bdb` |
| 12 | Regla BLOCK-OPENSSH-22 | `0a017a4abeac892f74afdf86` |
| 13 | Stop/Disable (2.ª vez) | `3412ad9a3b9f1db841ed38d9` |
| 14 | Bloqueo + Remove-WindowsCapability | `93339ec7e80b4581fdc9c26d` |
| 15 | Verificación bloqueo y servicio | `843fd74a18b68980a77dab04` |
| 16 | Auditoría de claves (perfil) | `eda0b55c6fde95fb2d2918a8` |
| 17 | Limpieza por perfil | `71e4693c38f7916e795a6e4e` |
| 18 | Auditoría en 2 ficheros | `c3393ff7064dfb5ed424ea6a` |
| 19 | Eliminación de la clave | `bef460d034d8f20527e0103f` |
| 20 | Cuentas locales | `c16d0e218b28300ee6cacb01` |
| 21 | Reset de contraseña | `8ba44abba7abf9ce9d9359bd` |
| 22 | Reauditoría final | `c0046e3cb09a8e939288cd52` |

### B.1 Ficha del incidente

Está cumplimentada en el apartado 2.6 y disponible en `plantillas/ficha_incidente.md`.



### B.2 Comunicación interna

Ver el apartado 5.1 y `plantillas/comunicacion_interna.md`.


