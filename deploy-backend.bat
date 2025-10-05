@echo off
echo Starting Hospital Management System Backend Deployment...

:: Check if Node.js is installed
node --version >nul 2>&1
if errorlevel 1 (
    echo Error: Node.js is not installed. Please install Node.js first.
    pause
    exit /b 1
)

:: Install dependencies
echo Installing dependencies...
npm install

:: Initialize database
echo Initializing database...
npm run init-db

:: Start the server
echo Starting server...
npm start

echo.
echo Hospital Management System Backend is running!
echo.
echo Access points:
echo - API: http://localhost:5000/api
echo - Web Client: http://localhost:5000
echo.
echo To access from other devices on the network, use:
echo http://YOUR_LOCAL_IP:5000
pause