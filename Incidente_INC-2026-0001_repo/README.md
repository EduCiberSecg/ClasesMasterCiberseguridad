# INC-2026-0001 · Gestión de un incidente de ciberseguridad

Trabajo práctico individual: respuesta (Blue Team) a un incidente de phishing que acaba con la ejecución de un
script que instala un servidor SSH con una clave pública del atacante.

## Resumen
- **Ataque:** el script `Proyecto_ssh.bat` (archivo original *definitivo sin discord.bat*) eleva privilegios,
  instala OpenSSH Server, deja `sshd` en automático, inyecta la clave `ssh-ed25519 ... kali-windows` en
  `authorized_keys`, abre el 22/TCP y el ping en el firewall y genera un informe con las IP.
- **Respuesta:** detección con `netstat`, parada y deshabilitado de `sshd`, borrado de reglas de firewall,
  regla `BLOCK-OPENSSH-22`, desinstalación de la capability, eliminación de la clave y reset de contraseña.

## Contenido
- `INFORME.md` ·  
- `figuras/` · diagramas del informe (PNG)
- `scripts/Proyecto_ssh.bat` · artefacto analizado. **No ejecutar fuera de una VM aislada**: instala una puerta trasera. ADEMAS HAY UNA QUE SE PUEDE HABILITAR PARA ENVIO DE INFORME A DISCORD
- `evidencias/capturas/` · cap01.png ... cap22.png, capturas reales del laboratorio
- `evidencias/hashes.txt` · SHA-256 del artefacto y de las capturas
- `plantillas/` · ficha del incidente y comunicación interna

## SHA-256 del artefacto
`4cb3fb14d327d66424c2b5d3bb7db8308864449800727183db0d2c30be6feb73` (8 043 bytes, 141 líneas)


## Entorno
VM Windows 11 («CISO», 10.10.10.30) y VM Kali Linux («edu-5022», 10.10.10.100) en red aislada y autorizada.


##el scprit informe discord se debe añadir webhook para que ya funcione por LOPD no eh puesto mi webhook
