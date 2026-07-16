@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Scannerador - Crear y compartir carpeta del scanner

REM ================================================================
REM  Scannerador.bat
REM  Flujo unico:
REM   1) Crea y comparte la carpeta "scanner" (Everyone en
REM      lectura/escritura). No crea cuentas ni cambia politicas.
REM   2) Copia la ruta de red (UNC) al portapapeles, lista para pegar.
REM   3) Crea un acceso directo en el Escritorio.
REM   4) Pide la IP de la impresora y la abre en el navegador
REM      (SOLO la IP, sin prefijo http/https).
REM
REM  NOTA: escrito sin acentos ni enes para evitar problemas de
REM        codificacion en la consola de Windows.
REM  Ejecutar SIEMPRE como Administrador.
REM ================================================================

REM ---------- Auto-elevacion a Administrador ----------
net session >nul 2>&1
if %errorlevel% NEQ 0 (
    echo Solicitando privilegios de Administrador...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs" >nul 2>&1
    exit /b
)

REM ---------- Rutas y valores por defecto ----------
set "SCRIPT_DIR=%~dp0"

cls
echo ================================================================
echo            SCANNERADOR - Crear y compartir carpeta
echo ================================================================
echo.

call :PARTE1
call :ABRIR_NAVEGADOR

echo.
pause
goto END


REM ================================================================
REM  PARTE 1 - Crear y compartir la carpeta scanner
REM ================================================================
:PARTE1
echo ===== Crear y compartir carpeta scanner =====

REM ---- Detectar unidad base: D: si existe; si no, el perfil del usuario en C: ----
vol D: >nul 2>&1 && (set "BASE=D:") || (set "BASE=%USERPROFILE%")
echo   Unidad base seleccionada: !BASE!

REM ---- Buscar un nombre de carpeta/recurso que no exista ----
set "SCANDIR=!BASE!\scanner"
set "SHARE=scanner"
set /a n=0
:UNIQ
if exist "!SCANDIR!" goto BUMP
net share "!SHARE!" >nul 2>&1 && goto BUMP
goto MAKE
:BUMP
set /a n+=1
set "SCANDIR=!BASE!\scanner_!n!"
set "SHARE=scanner_!n!"
goto UNIQ
:MAKE
md "!SCANDIR!" 2>nul
if not exist "!SCANDIR!" (
    echo   ERROR: no se pudo crear "!SCANDIR!".
    goto :eof
)
echo   Carpeta creada: !SCANDIR!

REM ---- Resolver el nombre local del grupo "Everyone"/"Todos" por su SID ----
set "EVERYONE=Everyone"
for /f "usebackq delims=" %%G in (`powershell -NoProfile -Command "(New-Object System.Security.Principal.SecurityIdentifier('S-1-1-0')).Translate([System.Security.Principal.NTAccount]).Value"`) do set "EVERYONE=%%G"

REM ---- Permisos NTFS por SID (Everyone = Full -> el asistente lo muestra como "Lectura y escritura") ----
icacls "!SCANDIR!" /grant *S-1-1-0:^(OI^)^(CI^)F >nul 2>&1

REM ---- Compartir el recurso: Everyone con FULL (lectura/escritura completa) ----
net share !SHARE!="!SCANDIR!" /GRANT:"!EVERYONE!",FULL /REMARK:"Scanner en red - Scannerador"
if errorlevel 1 (
    echo   ERROR: no se pudo compartir el recurso "!SHARE!".
    goto :eof
)

REM ---- Tomar la ruta de acceso a la red ----
set "UNC=\\%COMPUTERNAME%\!SHARE!"

REM ---- Copiar la ruta de red al portapapeles (lista para pegar) ----
set "CLIPOK="
powershell -NoProfile -Command "Set-Clipboard -Value '!UNC!'" >nul 2>&1 && set "CLIPOK=1"

echo.
echo   -------------------------------------------------------------
echo   Carpeta        : !SCANDIR!
echo   Recurso (share): !SHARE!   (Everyone = lectura/escritura)
echo   RUTA DE RED    : !UNC!
echo   -------------------------------------------------------------
if defined CLIPOK (
    echo   Ruta copiada al portapapeles ^(Ctrl+V para pegarla^).
) else (
    echo   ^(No se pudo copiar la ruta al portapapeles; copiala a mano^)
)

REM ---- Crear acceso directo a la carpeta del scanner en el Escritorio ----
powershell -NoProfile -Command "try{ $w=New-Object -ComObject WScript.Shell; $d=[Environment]::GetFolderPath('Desktop'); $p=Join-Path $d '!SHARE!.lnk'; $s=$w.CreateShortcut($p); $s.TargetPath='!SCANDIR!'; $s.WorkingDirectory='!SCANDIR!'; $s.Description='Carpeta compartida del scanner'; $s.Save(); Write-Host ('   Acceso directo creado: ' + $p) }catch{ Write-Host '   No se pudo crear el acceso directo en el Escritorio' }"
goto :eof


REM ================================================================
REM  Abrir la UI remota de la impresora en el navegador (SOLO la IP)
REM ================================================================
:ABRIR_NAVEGADOR
echo.
echo ===== Abrir la impresora en el navegador =====
set "IP="
set /p "IP=  IP de la impresora (ej. 192.168.1.50) o Enter para omitir: "
if not defined IP (
    echo   ^(No se abrio el navegador^)
    goto :eof
)
powershell -NoProfile -Command "$ip='!IP!'; $ok=$false; try{ $progId=(Get-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\Shell\Associations\UrlAssociations\http\UserChoice' -ErrorAction Stop).ProgId; $cmd=(Get-ItemProperty ('Registry::HKEY_CLASSES_ROOT\'+$progId+'\shell\open\command') -ErrorAction Stop).'(default)'; $q=[char]34; if($cmd -match ('^\s*'+$q+'([^'+$q+']+)'+$q)){$exe=$matches[1]} elseif($cmd -match '^\s*(\S+)'){$exe=$matches[1]}; if($exe -and (Test-Path $exe)){Start-Process -FilePath $exe -ArgumentList $ip; $ok=$true} }catch{}; if(-not $ok){ try{ Start-Process ('http://'+$ip); $ok=$true }catch{} }; if($ok){Write-Host ('   Navegador abierto en: '+$ip)}else{Write-Host ('   No se pudo abrir el navegador; escribe '+$ip+' a mano')}"
goto :eof


:END
endlocal
exit /b 0
