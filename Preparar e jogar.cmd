@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0" || exit /b 1
set "game=Farol de Cinzas.exe"
if not exist "Fonte\project.godot" goto extract
echo Preparando as cartas e a arena ilustrada...
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; Add-Type -Path 'preparo\MontarPacote.cs'; [PacoteFarol]::Criar((Get-Location).Path)"
if errorlevel 1 goto packfail
if exist "%game%" goto play
set "scratch=%TEMP%\Farol-%RANDOM%-%RANDOM%-%RANDOM%"
if exist "%scratch%" goto fail
mkdir "%scratch%" || goto fail
set "model=%APPDATA%\Godot\export_templates\4.4.1.stable\windows_release_x86_64.exe"
if exist "%model%" goto local
echo Preparando Farol de Cinzas para Windows x64...
echo Obtendo o motor oficial da Godot. Esta etapa usa internet apenas uma vez.
set "csc=%SystemRoot%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if not exist "%csc%" set "csc=%SystemRoot%\Microsoft.NET\Framework\v4.0.30319\csc.exe"
if not exist "%csc%" goto archive
"%csc%" /nologo /target:exe /out:"%scratch%\ObterMotor.exe" /reference:System.IO.Compression.dll "preparo\ObterMotor.cs"
if errorlevel 1 goto archive
"%scratch%\ObterMotor.exe" "%scratch%\motor.exe"
if not errorlevel 1 goto validate
:archive
echo Usando o arquivo completo de modelos da Godot. Este download pode levar alguns minutos.
curl.exe --fail --location --retry 2 --output "%scratch%\modelos.tpz" "https://github.com/godotengine/godot-builds/releases/download/4.4.1-stable/Godot_v4.4.1-stable_export_templates.tpz"
if errorlevel 1 goto fail
tar.exe -xOf "%scratch%\modelos.tpz" templates/windows_release_x86_64.exe > "%scratch%\motor.exe"
if errorlevel 1 goto fail
del "%scratch%\modelos.tpz"
goto validate
:local
copy /b "%model%" "%scratch%\motor.exe" >nul || goto fail
:validate
echo Verificando cartas, queima e retomada da expedicao...
start "" /wait "%scratch%\motor.exe" --headless --main-pack "%CD%\Farol de Cinzas.pck" --fixed-fps 60 --quit-after 1200 --log-file "%scratch%\verificacao.log" -- --verificar
if errorlevel 1 goto fail
findstr /c:"FAROL_TESTE_OK" "%scratch%\verificacao.log" >nul || goto fail
if exist "%game%" goto play
copy /b "%scratch%\motor.exe" "%CD%\Farol de Cinzas.preparando" >nul || goto fail
ren "Farol de Cinzas.preparando" "Farol de Cinzas.exe" || goto fail
del "%scratch%\motor.exe"
if exist "%scratch%\ObterMotor.exe" del "%scratch%\ObterMotor.exe"
del "%scratch%\verificacao.log"
rd "%scratch%"
:play
if /i "%~1"=="--verificar" goto testar
start "" "%CD%\Farol de Cinzas.exe"
exit /b 0
:testar
start "" /wait "%CD%\Farol de Cinzas.exe" --headless --fixed-fps 60 --quit-after 1200 -- --verificar
exit /b %errorlevel%
:packfail
echo A montagem do pacote falhou. Abra Fonte\project.godot no editor Godot e pressione F5.
pause
exit /b 1
:extract
echo Extraia todo o ZIP antes de abrir o jogo.
pause
exit /b 1
:fail
echo A preparacao nao terminou. Detalhes e arquivos temporarios em "%scratch%".
if exist "%scratch%\verificacao.log" type "%scratch%\verificacao.log"
pause
exit /b 1
