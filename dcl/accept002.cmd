@echo off
setlocal
cd /d "%~dp0" || exit /b 1
python -B accept002.py
exit /b %errorlevel%
