@echo off
setlocal
title Corrigir icones brancos na barra de tarefas

REM ===== 1. Verificar Administrador e pedir elevacao =====
fltmc >nul 2>&1
if errorlevel 1 (
    echo Solicitando permissao de Administrador...
    set "SCRIPT=%~f0"
    powershell -NoProfile -Command "Start-Process -FilePath $env:SCRIPT -Verb RunAs"
    if errorlevel 1 (
        echo Permissao negada. Nada foi alterado.
        pause
    )
    exit /b
)

set "FALHA=0"
echo ==================================================
echo   Correcao de icones brancos na barra de tarefas
echo ==================================================
echo Salve seus trabalhos. A barra de tarefas vai sumir por alguns segundos.
echo Pressione uma tecla para comecar ou feche a janela para cancelar.
pause >nul

REM ===== 2. Restaurar associacoes de .png e .ico =====
echo.
echo [1/3] Restaurando o registro de .png e .ico...
reg add "HKCR\.png" /ve /t REG_SZ /d pngfile /f >nul || set "FALHA=1"
reg add "HKCR\.ico" /ve /t REG_SZ /d icofile /f >nul || set "FALHA=1"

REM ===== 3. Apagar subchaves de .png\shellex, mantendo shellex =====
echo [2/3] Limpando as subchaves de .png\shellex...
for /f "delims=" %%K in ('reg query "HKCR\.png\shellex" 2^>nul ^| findstr /i /l /c:"\\shellex\\"') do (
    reg delete "%%K" /f >nul || set "FALHA=1"
)

REM ===== 4. Reiniciar o Explorer e limpar o cache de icones =====
echo [3/3] Limpando o cache de icones...
taskkill /f /im explorer.exe >nul 2>&1
timeout /t 2 /nobreak >nul

del /f /q /a "%localappdata%\IconCache.db" >nul 2>&1
del /f /q /a "%localappdata%\Microsoft\Windows\Explorer\iconcache*" >nul 2>&1

echo Reiniciando o Explorer...
tasklist /fi "imagename eq explorer.exe" /fi "username eq %USERDOMAIN%\%USERNAME%" 2>nul | find /i "explorer.exe" >nul
if not errorlevel 1 goto FIM

REM Inicia o Explorer sem privilegios de Administrador, para os apps da Store abrirem normalmente
powershell -NoProfile -Command "$u=[Security.Principal.WindowsIdentity]::GetCurrent().Name; $a=New-ScheduledTaskAction -Execute ($env:SystemRoot+'\explorer.exe'); $p=New-ScheduledTaskPrincipal -UserId $u -LogonType Interactive -RunLevel Limited; $s=New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan); Register-ScheduledTask -TaskName 'ReiniciarExplorerTemp' -Action $a -Principal $p -Settings $s -Force | Out-Null; Start-ScheduledTask -TaskName 'ReiniciarExplorerTemp'; Start-Sleep 3; Unregister-ScheduledTask -TaskName 'ReiniciarExplorerTemp' -Confirm:$false" >nul 2>&1

tasklist /fi "imagename eq explorer.exe" 2>nul | find /i "explorer.exe" >nul
if errorlevel 1 start "" "%SystemRoot%\explorer.exe"

:FIM
REM ===== 5. Mensagem final =====
echo.
if "%FALHA%"=="0" (
    echo Concluido com sucesso!
) else (
    echo Concluido, mas alguma alteracao no registro falhou. Veja as mensagens acima.
)
echo Se algum icone continuar branco, reinicie o computador.
echo.
echo Pressione qualquer tecla para fechar...
pause >nul
exit /b
