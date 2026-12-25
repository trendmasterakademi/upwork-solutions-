@echo off
cd /d "%~dp0"
where node >nul 2>nul || (echo Node.js 24 LTS gerekli. & pause & exit /b 1)
node server.ts --open
pause
