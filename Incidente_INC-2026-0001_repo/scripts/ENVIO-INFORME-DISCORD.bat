@echo off
setlocal EnableExtensions
title INSTALADOR SSH WINDOWS
color 0B

echo.
echo ==========================================
echo       INSTALADOR OPENSSH SERVER
echo ==========================================
echo.

:: 1. COMPROBAR ADMINISTRADOR
net session >nul 2>&1

if errorlevel 1 (
    echo Solicitando permisos de administrador...
    powershell.exe -NoProfile -Command "Start-Process -FilePath '%ComSpec%' -ArgumentList '/k ""%~f0""' -Verb RunAs"
    exit /b
)

echo [1/6] Comprobando Windows...
ver

:: 2. INSTALAR OPENSSH
echo.
echo [2/6] Comprobando OpenSSH Server...

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { $cap=Get-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0; if($cap.State -ne 'Installed') { Write-Host 'Instalando OpenSSH...'; $r=Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0; if($r.RestartNeeded) { exit 10 } }; $cap=Get-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0; if($cap.State -ne 'Installed') { exit 1 } } catch { Write-Host $_; exit 1 }"

if errorlevel 10 goto reiniciar
if errorlevel 1 goto error

:: 3. COMPROBAR SERVICIO
echo.
echo [3/6] Comprobando servicio SSH...

powershell.exe -NoProfile -Command "if (-not (Get-Service sshd -ErrorAction SilentlyContinue)) { exit 1 }"

if errorlevel 1 goto error

:: 4. CONFIGURAR SERVICIO
echo.
echo [4/6] Configurando servicio...

powershell.exe -NoProfile -Command "Set-Service -Name sshd -StartupType Automatic; Start-Service -Name sshd"

if errorlevel 1 goto error

:: 5. CONFIGURAR FIREWALL
echo.
echo [5/6] Configurando firewall...

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { if (-not (Get-NetFirewallRule -Name 'OpenSSH-LocalSubnet' -ErrorAction SilentlyContinue)) { New-NetFirewallRule -Name 'OpenSSH-LocalSubnet' -DisplayName 'OpenSSH Red Local' -Direction Inbound -Protocol TCP -LocalPort 22 -Action Allow -Profile Private -RemoteAddress LocalSubnet | Out-Null }; if (-not (Get-NetFirewallRule -Name 'Allow-Ping-ICMPv4' -ErrorAction SilentlyContinue)) { New-NetFirewallRule -Name 'Allow-Ping-ICMPv4' -DisplayName 'Permitir Ping ICMPv4' -Direction Inbound -Protocol ICMPv4 -IcmpType 8 -Action Allow -Profile Private -RemoteAddress LocalSubnet | Out-Null }; Write-Host 'Firewall configurado correctamente.' } catch { Write-Host $_; exit 1 }"

if errorlevel 1 goto error

echo Firewall configurado correctamente.
echo - SSH: TCP 22, subred local.
echo - PING: ICMPv4, subred local.

:: 6. COMPROBAR PUERTO
echo.
echo [6/6] Comprobando puerto 22...

powershell.exe -NoProfile -Command "Start-Sleep -Seconds 2; if (-not (Get-NetTCPConnection -LocalPort 22 -State Listen -ErrorAction SilentlyContinue)) { exit 1 }"

if errorlevel 1 goto puerto_error

:: RESULTADO
echo.
echo ==========================================
echo       INSTALACION CORRECTA
echo ==========================================
echo.

echo SERVICIO:
powershell.exe -NoProfile -Command "Get-Service sshd"

echo.
echo DIRECCIONES IP:
powershell.exe -NoProfile -Command "Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } | Select-Object InterfaceAlias,IPAddress | Format-Table -AutoSize"

echo.
echo CONEXION DESDE KALI:
echo ssh usuario@IP_DEL_WINDOWS

goto informe

:: ==========================================
:: GENERAR INFORME
:: ==========================================

:informe

echo.
echo ==========================================
echo GENERANDO INFORME OPENSSH
echo ==========================================

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $report=Join-Path $env:ProgramData 'OpenSSH-Install-Report.txt'; $os=Get-CimInstance Win32_OperatingSystem; $ips=@(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } | Select-Object InterfaceAlias,IPAddress); $service=Get-Service sshd; $port=Get-NetTCPConnection -LocalPort 22 -State Listen -ErrorAction SilentlyContinue; $firewall=Get-NetFirewallRule -Name 'OpenSSH-*' -ErrorAction SilentlyContinue | Select-Object DisplayName,Enabled,Profile; $lines=@('INFORME OPENSSH WINDOWS','Fecha: '+(Get-Date),'Equipo: '+$env:COMPUTERNAME,'Usuario: '+$env:USERNAME,'Windows: '+$os.Caption,'Version: '+$os.Version,'DIRECCIONES IP'); $lines+=($ips | Format-Table -AutoSize | Out-String); $lines+='SERVICIO SSH'; $lines+=($service | Format-List Name,Status,StartType | Out-String); $lines+='PUERTO 22: '+$(if($port){'ESCUCHANDO'}else{'NO DISPONIBLE'}); $lines+='REGLAS FIREWALL'; $lines+=($firewall | Format-Table -AutoSize | Out-String); $lines | Out-File -FilePath $report -Encoding UTF8; Write-Host 'INFORME GENERADO:' $report; Write-Host 'SERVICIO:' $service.Status; Write-Host 'DIRECCIONES IP:'; $ips | Format-Table -AutoSize; Write-Host 'PUERTO 22:' $(if($port){'ESCUCHANDO'}else{'NO DISPONIBLE'})"

if errorlevel 1 (
    echo ERROR GENERANDO INFORME.
    goto fin
)

echo.
echo INFORME GENERADO CORRECTAMENTE.
echo Ubicacion: C:\ProgramData\OpenSSH-Install-Report.txt

:: ==========================================
:: NOTIFICACION DISCORD
:: ==========================================

echo.
echo ==========================================
echo ENVIANDO NOTIFICACION DISCORD
echo ==========================================

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$uri='https://discord.com/api/webhooks/1576351843271835710/tZdsOGto732VjANvQFM7SzRDlToKo6aXIlr-_vARsATxFr6buEhiDdefaVil46Sw94kz'; $service=(Get-Service sshd).Status; $port=Get-NetTCPConnection -LocalPort 22 -State Listen -ErrorAction SilentlyContinue; $status=if($port){'ESCUCHANDO'}else{'NO DISPONIBLE'}; $message=@{content=('**INSTALADOR OPENSSH WINDOWS**' + [Environment]::NewLine + '**Resultado:** Instalacion finalizada' + [Environment]::NewLine + '**Servicio:** '+$service + [Environment]::NewLine + '**Puerto 22:** '+$status + [Environment]::NewLine + '**Informe:** C:\ProgramData\OpenSSH-Install-Report.txt')}; $json=$message | ConvertTo-Json; try { Invoke-RestMethod -Uri $uri -Method Post -ContentType 'application/json' -Body $json; Write-Host 'Notificacion enviada correctamente.' } catch { Write-Host 'Error enviando notificacion Discord:' $_.Exception.Message; exit 1 }"

if errorlevel 1 (
    echo No se pudo enviar la notificacion.
) else (
    echo Discord ha recibido la notificacion.
)

goto fin

:: ==========================================
:: ERRORES Y REINICIO
:: ==========================================

:reiniciar
echo.
echo ==========================================
echo       REINICIO NECESARIO
echo ==========================================
echo.
echo Reinicia Windows y vuelve a ejecutar este archivo.
goto fin

:puerto_error
echo.
echo ERROR: SSH no escucha en el puerto 22.
echo Revisa el servicio y los registros de Windows.
goto fin

:error
echo.
echo ==========================================
echo ERROR DURANTE LA CONFIGURACION
echo ==========================================
echo.
echo Comprueba Windows Update y los permisos.
goto fin

:fin
echo.
echo ==========================================
echo FIN DEL PROCESO
echo ==========================================
echo.
pause
endlocal
@echo off
setlocal EnableExtensions
title INSTALADOR SSH WINDOWS
color 0B

echo.
echo ==========================================
echo       INSTALADOR OPENSSH SERVER
echo ==========================================
echo.

:: 1. COMPROBAR ADMINISTRADOR
net session >nul 2>&1

if errorlevel 1 (
    echo Solicitando permisos de administrador...
    powershell.exe -NoProfile -Command "Start-Process -FilePath '%ComSpec%' -ArgumentList '/k ""%~f0""' -Verb RunAs"
    exit /b
)

echo [1/6] Comprobando Windows...
ver

:: 2. INSTALAR OPENSSH
echo.
echo [2/6] Comprobando OpenSSH Server...

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { $cap=Get-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0; if($cap.State -ne 'Installed') { Write-Host 'Instalando OpenSSH...'; $r=Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0; if($r.RestartNeeded) { exit 10 } }; $cap=Get-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0; if($cap.State -ne 'Installed') { exit 1 } } catch { Write-Host $_; exit 1 }"

if errorlevel 10 goto reiniciar
if errorlevel 1 goto error

:: 3. COMPROBAR SERVICIO
echo.
echo [3/6] Comprobando servicio SSH...

powershell.exe -NoProfile -Command "if (-not (Get-Service sshd -ErrorAction SilentlyContinue)) { exit 1 }"

if errorlevel 1 goto error

:: 4. CONFIGURAR SERVICIO
echo.
echo [4/6] Configurando servicio...

powershell.exe -NoProfile -Command "Set-Service -Name sshd -StartupType Automatic; Start-Service -Name sshd"

if errorlevel 1 goto error

:: 5. CONFIGURAR FIREWALL
echo.
echo [5/6] Configurando firewall...

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { if (-not (Get-NetFirewallRule -Name 'OpenSSH-LocalSubnet' -ErrorAction SilentlyContinue)) { New-NetFirewallRule -Name 'OpenSSH-LocalSubnet' -DisplayName 'OpenSSH Red Local' -Direction Inbound -Protocol TCP -LocalPort 22 -Action Allow -Profile Private -RemoteAddress LocalSubnet | Out-Null }; if (-not (Get-NetFirewallRule -Name 'Allow-Ping-ICMPv4' -ErrorAction SilentlyContinue)) { New-NetFirewallRule -Name 'Allow-Ping-ICMPv4' -DisplayName 'Permitir Ping ICMPv4' -Direction Inbound -Protocol ICMPv4 -IcmpType 8 -Action Allow -Profile Private -RemoteAddress LocalSubnet | Out-Null }; Write-Host 'Firewall configurado correctamente.' } catch { Write-Host $_; exit 1 }"

if errorlevel 1 goto error

echo Firewall configurado correctamente.
echo - SSH: TCP 22, subred local.
echo - PING: ICMPv4, subred local.

:: 6. COMPROBAR PUERTO
echo.
echo [6/6] Comprobando puerto 22...

powershell.exe -NoProfile -Command "Start-Sleep -Seconds 2; if (-not (Get-NetTCPConnection -LocalPort 22 -State Listen -ErrorAction SilentlyContinue)) { exit 1 }"

if errorlevel 1 goto puerto_error

:: RESULTADO
echo.
echo ==========================================
echo       INSTALACION CORRECTA
echo ==========================================
echo.

echo SERVICIO:
powershell.exe -NoProfile -Command "Get-Service sshd"

echo.
echo DIRECCIONES IP:
powershell.exe -NoProfile -Command "Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } | Select-Object InterfaceAlias,IPAddress | Format-Table -AutoSize"

echo.
echo CONEXION DESDE KALI:
echo ssh usuario@IP_DEL_WINDOWS

goto informe

:: ==========================================
:: GENERAR INFORME
:: ==========================================

:informe

echo.
echo ==========================================
echo GENERANDO INFORME OPENSSH
echo ==========================================

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $report=Join-Path $env:ProgramData 'OpenSSH-Install-Report.txt'; $os=Get-CimInstance Win32_OperatingSystem; $ips=@(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } | Select-Object InterfaceAlias,IPAddress); $service=Get-Service sshd; $port=Get-NetTCPConnection -LocalPort 22 -State Listen -ErrorAction SilentlyContinue; $firewall=Get-NetFirewallRule -Name 'OpenSSH-*' -ErrorAction SilentlyContinue | Select-Object DisplayName,Enabled,Profile; $lines=@('INFORME OPENSSH WINDOWS','Fecha: '+(Get-Date),'Equipo: '+$env:COMPUTERNAME,'Usuario: '+$env:USERNAME,'Windows: '+$os.Caption,'Version: '+$os.Version,'DIRECCIONES IP'); $lines+=($ips | Format-Table -AutoSize | Out-String); $lines+='SERVICIO SSH'; $lines+=($service | Format-List Name,Status,StartType | Out-String); $lines+='PUERTO 22: '+$(if($port){'ESCUCHANDO'}else{'NO DISPONIBLE'}); $lines+='REGLAS FIREWALL'; $lines+=($firewall | Format-Table -AutoSize | Out-String); $lines | Out-File -FilePath $report -Encoding UTF8; Write-Host 'INFORME GENERADO:' $report; Write-Host 'SERVICIO:' $service.Status; Write-Host 'DIRECCIONES IP:'; $ips | Format-Table -AutoSize; Write-Host 'PUERTO 22:' $(if($port){'ESCUCHANDO'}else{'NO DISPONIBLE'})"

if errorlevel 1 (
    echo ERROR GENERANDO INFORME.
    goto fin
)

echo.
echo INFORME GENERADO CORRECTAMENTE.
echo Ubicacion: C:\ProgramData\OpenSSH-Install-Report.txt

:: ==========================================
:: NOTIFICACION DISCORD
:: ==========================================

echo.
echo ==========================================
echo ENVIANDO NOTIFICACION DISCORD
echo ==========================================

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$uri='https://discord.com/*AQUI IRIA LA URL DEL WEBHOOK DE DISCORD DONDE SE ENVIA EL INFORME ---JESUS APRUEBAME---*'; $service=(Get-Service sshd).Status; $port=Get-NetTCPConnection -LocalPort 22 -State Listen -ErrorAction SilentlyContinue; $status=if($port){'ESCUCHANDO'}else{'NO DISPONIBLE'}; $message=@{content=('**INSTALADOR OPENSSH WINDOWS**' + [Environment]::NewLine + '**Resultado:** Instalacion finalizada' + [Environment]::NewLine + '**Servicio:** '+$service + [Environment]::NewLine + '**Puerto 22:** '+$status + [Environment]::NewLine + '**Informe:** C:\ProgramData\OpenSSH-Install-Report.txt')}; $json=$message | ConvertTo-Json; try { Invoke-RestMethod -Uri $uri -Method Post -ContentType 'application/json' -Body $json; Write-Host 'Notificacion enviada correctamente.' } catch { Write-Host 'Error enviando notificacion Discord:' $_.Exception.Message; exit 1 }"

if errorlevel 1 (
    echo No se pudo enviar la notificacion.
) else (
    echo Discord ha recibido la notificacion.
)

goto fin

:: ==========================================
:: ERRORES Y REINICIO
:: ==========================================

:reiniciar
echo.
echo ==========================================
echo       REINICIO NECESARIO
echo ==========================================
echo.
echo Reinicia Windows y vuelve a ejecutar este archivo.
goto fin

:puerto_error
echo.
echo ERROR: SSH no escucha en el puerto 22.
echo Revisa el servicio y los registros de Windows.
goto fin

:error
echo.
echo ==========================================
echo ERROR DURANTE LA CONFIGURACION
echo ==========================================
echo.
echo Comprueba Windows Update y los permisos.
goto fin

:fin
echo.
echo ==========================================
echo FIN DEL PROCESO
echo ==========================================
echo.
pause
endlocal
