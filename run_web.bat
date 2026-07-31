@echo off
echo Starting local web server for Flutter Web App...
start /b python -m http.server 8080
timeout /t 2 /nobreak >nul
echo Opening Web App in your default browser (Chrome/Brave/Edge)...
start http://localhost:8080/webbrowser/index.html
echo Server is running! Do not close this window until you are done.
