#!/bin/bash

echo "🏥 Hospital Management System - Starting on macOS/Linux..."
echo ""

# Check if we're in the backend directory
if [ ! -f "package.json" ]; then
    echo "❌ Please run this script from the backend directory"
    exit 1
fi

# Check prerequisites
echo "🔍 Checking prerequisites..."

if ! command -v node &> /dev/null; then
    echo "❌ Node.js is not installed. Please install Node.js from https://nodejs.org"
    exit 1
fi

if ! command -v npm &> /dev/null; then
    echo "❌ npm is not available"
    exit 1
fi

if ! command -v flutter &> /dev/null; then
    echo "❌ Flutter is not installed or not in PATH"
    echo "   Please install Flutter from https://flutter.dev"
    exit 1
fi

echo "✅ All prerequisites found"

# Get network IPs for display
get_network_ips() {
    if command -v ip &> /dev/null; then
        ip -o addr show scope global | awk '{gsub(/\/.*/,""); print $4}'
    else
        ifconfig | grep "inet " | grep -v 127.0.0.1 | awk '{print $2}'
    fi
}

# Setup process
echo ""
echo "📦 Installing dependencies..."
npm install

echo "🗄️ Initializing database..."
node scripts/init-database.js

echo "🔐 Initializing role permissions..."
node scripts/init-permissions.js

echo "📱 Building Flutter web app..."
cd ../hospital_management_client
flutter clean
flutter pub get
flutter build web --release
cd ../backend

echo ""
echo "🎉 Hospital Management System is ready!"
echo ""
echo "📱 Access URLs:"
echo "   Local: http://localhost:5000"
echo ""
echo "🌐 Network Access:"
get_network_ips | while read ip; do
    echo "   http://$ip:5000"
done
echo ""
echo "🔑 Default Login:"
echo "   Username: admin"
echo "   Password: admin123"
echo ""
echo "⚡ Starting server... Press Ctrl+C to stop"
echo ""

# Start the server
node app.js