@echo off
chcp 65001 >nul
title Minecraft Stop
set SSH=C:\Program Files\Git\usr\bin\ssh.exe
set KEY=%USERPROFILE%\.ssh\id_ed25519_key
set HOST=user@192.168.1.50
echo Stopping server (saving world)...
"%SSH%" -i "%KEY%" -p 22 -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL -o ConnectTimeout=10 %HOST% "cd ~/mc && ./mc-stop.sh < /dev/null"
echo.
pause