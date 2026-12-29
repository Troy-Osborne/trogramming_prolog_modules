@echo off
setlocal
cd /d "%~dp0" || exit /b 1
python -B accept.py
exit /b %errorlevel%
