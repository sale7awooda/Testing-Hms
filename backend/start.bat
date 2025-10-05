@echo off
chcp 65001 >nul
echo 🏥 Hospital Management System - Starting on Windows...
echo.

:: Check if we're in the backend directory
if not exist "package.json" (
    echo ❌ Please run this script from the backend directory
    pause
    exit /b 1
)

:: Check prerequisites
echo 🔍 Checking prerequisites...

node --version >nul 2>&1
if errorlevel 1 (
    echo ❌ Node.js is not installed. Please install Node.js from https://nodejs.org
    pause
    exit /b 1
)

npm --version >nul 2>&1
if errorlevel 1 (
    echo ❌ npm is not available
    pause
    exit /b 1
)

flutter --version >nul 2>&1
if errorlevel 1 (
    echo ❌ Flutter is not installed or not in PATH
    echo    Please install Flutter from https://flutter.dev
    pause
    exit /b 1
)

echo ✅ All prerequisites found
echo.

:: Setup process
echo 📦 Installing dependencies...
npm install

echo 🗄️ Initializing database...
node scripts\init-database.js

echo 📱 Building Flutter web app...
cd ..\hospital_management_client
flutter clean
flutter pub get
flutter build web --release
cd ..\backend

echo.
echo 🎉 Hospital Management System is ready!
echo.
echo 📱 Access URLs:
echo    Local: http://localhost:5000
echo.
echo 🌐 Network Access:
for /f "tokens=2 delims=:" %%i in ('ipconfig ^| findstr "IPv4"') do (
    set ip=%%i
    set ip=!ip: =!
    echo    http://!ip!:5000
)
echo.
echo 🔑 Default Login:
echo    Username: admin
echo    Password: admin123
echo.
echo ⚡ Starting server... Press Ctrl+C to stop
echo.

:: Start the server
node app.js

pause