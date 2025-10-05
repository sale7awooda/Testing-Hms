const { execSync } = require('child_process');
const fs = require('fs');
const path = require('path');
const os = require('os');

console.log('🏥 Hospital Management System - Starting...\n');

// Platform detection
const isWindows = os.platform() === 'win32';
const isMac = os.platform() === 'darwin';

try {
  // Check if we're in the right directory
  if (!fs.existsSync('package.json')) {
    console.log('❌ Please run this script from the backend directory');
    process.exit(1);
  }

  console.log('📦 Installing/updating dependencies...');
  execSync('npm install', { stdio: 'inherit' });

  console.log('🗄️ Initializing database...');
  execSync('node scripts/init-database.js', { stdio: 'inherit' });

  console.log('📱 Building Flutter web app...');
  const flutterPath = path.join('..', 'hospital_management_client');
  execSync('flutter clean', { cwd: flutterPath, stdio: 'inherit' });
  execSync('flutter pub get', { cwd: flutterPath, stdio: 'inherit' });
  execSync('flutter build web --release', { cwd: flutterPath, stdio: 'inherit' });

  console.log('\n🎉 System ready! Starting server...');
  console.log('📱 Access at: http://localhost:5001');
  console.log('🔑 Login: admin / admin123');
  console.log('\n⚡ Server running... Press Ctrl+C to stop\n');

  // Start the server
  execSync('node app.js', { stdio: 'inherit' });

} catch (error) {
  console.log('❌ Error:', error.message);
  process.exit(1);
}