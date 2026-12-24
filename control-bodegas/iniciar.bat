@echo off
cd /d "%~dp0"
title Naturisa - Control de Bodegas

rem Si el servidor ya estaba levantado no se arranca otro: se abre el navegador.
netstat -ano | findstr /c:"LISTENING" | findstr /c:":3002 " >nul
if not errorlevel 1 (
    echo  El servidor ya estaba abierto. Abriendo el navegador...
    start "" "http://localhost:3002/"
    exit /b 0
)

where python >nul 2>nul
if errorlevel 1 (
    echo.
    echo  No se encontro Python en el PATH, y el tablero lo necesita
    echo  para hablar con SAP. Instalalo o avisa a sistemas.
    echo.
    pause
    exit /b 1
)

echo.
echo  Iniciando Control de Bodegas...
echo  El navegador se abrira solo. Cierra esta ventana para detener el servidor.
echo.
python ..\comun\server.py ..\control-bodegas\control-bodegas.html 3002

echo.
echo  El servidor se detuvo.
pause
